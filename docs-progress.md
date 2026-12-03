# 99Vidas → R36S — notas técnicas do port

Atualizado em 2026-12-03. Port na rota **apk**: o dado do jogo roda no player Android nativo que
vem dentro da própria build, via runtime `ua_host` (aarch64) do PortMaster-Unity. Nenhum asset é
convertido e não há camada de tradução x86.

**Status:** release `out/99vidas.zip` (8,0 MB) montado; no rig emulado o jogo vai de `LOADING ...`
a título → menu → campanha → escolha de personagem → fase. Falta teste no aparelho e as capturas
de submissão.

## 1. Alvo

- **R36S**: RK3326 (Cortex-A35 ×4), Mali-G31 MP2, 1 GB RAM, 640x480, ArkOS/dArkOS.
- PortMaster-Unity → `ua_host64`, OpenGL ES 3 (o player não oferece Vulkan).
- Requisito de plataforma: aarch64.

## 2. Base do jogo (medido no pacote)

- `com.qubyte.mobile.novenovevidas` **v1.0.6** (versionCode 37), minSdk 22 / targetSdk 31.
- **Unity 2021.3.11f1, IL2CPP**, arm64-v8a (+ armeabi-v7a).
- APK base (49,7 MB) vem **sem conteúdo**: `assets/bin/Data/data.unity3d` = 976 KB (managers, GUI,
  fontes), sem StreamingAssets.
- O jogo está no **OBB** (`main.37.com.qubyte.mobile.novenovevidas.obb`, 176 MB):
  `data.unity3d` 134 MB + 19 `sharedassetsN.resource`.
- `unity_obb_guid` = `aa6c8a15-6aa4-4538-a056-df59fb6ef2d8`, idêntico no APK (`assets/unity_obb_guid`)
  e no OBB — é o que o player usa para achar o dado.
- Conteúdo do OBB (UnityPy): 35.350 GameObjects, 1096 Texture2D, 5554 meshes.
- **Formatos de textura** (1096): 851 RGBA32, 99 ETC_RGB4, 63 ETC2_RGBA8, 49 RGB24, 34 Alpha8;
  maior 1920x1080. Nenhuma **BC/DXT** — não há passo de conversão para ASTC nem o risco de o Unity
  descompactar tudo em RAM, que é o que derruba aparelho de 1 GB.
- Cenas do build: `LaunchGameScene, Intro, TitleScreen, OnlineLobby, Tutorial, Splashes,
  CharacterSelect, LevelSelectScreen, LevelTransitionScreen, Level01..Level08`.
- Input no build mobile: `TouchJoystickInput`, `MobileAnalogic`, `VariableJoystick`, além de
  `GenericJoystickInput` / `GetJoystickNames` — o controle do R36S entra como joystick Unity.
- SDKs neutralizados por shim: Google Play Games v2, AdMob, Billing (`BILLING_UNAVAILABLE`).

## 3. Rota

`pmu port check` no xapk → `[yes] apk`, sem doadores, nada a converter.

**O Cuphead não é precedente desta rota.** O único port publicado do toolkit é rota **A**
(`mono-arm64`): dado de um build Mono + o player Android ARM64 da Unity + Mono aarch64 embarcado —
55–60 fps num RG34XX-SP (H700, Mali-G31, 1 GB). Aqui a rota é **D (apk)**: a receita do Cuphead não
se aplica, porque ela parte do dado de um build Mono de PC, e o que existe deste jogo é o build
Android com IL2CPP.

Teto medido do toolkit para esta combinação: **Unity 2021.3 IL2CPP 64-bit na rota D chegou ao
título** em handheld (as builds de 2020.3 e 2022.3 IL2CPP 64-bit também: título, a 59,6 fps, ou
30 fps quando o jogo mantém o default Android de 30). No rig nós passamos do título — falta o
hardware.

## 4. Ambiente

- Toolkit `wild1walker/portmaster-unity` com submódulo libhybris; `pmu` nativo x86_64 compilado de
  `setup-rs` (`cargo build --release -p pmu`, ~1 min).
- Imagens Docker arm64, nesta ordem (o `ua-rust` parte de `ua-port-rehearse`):
  1. `ua-port-rehearse` ← `tools/port/rehearse/Dockerfile`
  2. `ua-rust` ← `setup-rs/docker/Dockerfile` (precisa de `setup-rs/docker/7zzs.aarch64`)
  3. `ua-rust` ← `setup-rs/docker/Dockerfile.gcc10`
  4. `ua-build-arm64` (gerada pelo próprio `port package`)
- `qemu-user-static` no binfmt para containers `--platform linux/arm64`.
- UnityPy 1.25.4 em venv próprio (inspeção do OBB).
- `7zzs.aarch64` só existe no `PortMaster.zip` do **PortMaster-GUI**, não no `PortMaster-New`.

```bash
pmu port check  <xapk>
pmu port new    99vidas --data <xapk> --route apk --out port
pmu port package port --out port/out
pmu diagnose    <work>/emuroot/run.log

# ensaio: setup em container aarch64 + rig emulado (QEMU + llvmpipe)
PM_7ZZ=<repo>/setup-rs/docker/7zzs.aarch64 tools/port/rehearse.sh \
  port/out/99vidas.zip <xapk> <work> 180
```

## 5. Configuração do port

`port.toml`: rota `apk`, `package = com.qubyte.mobile.novenovevidas`,
`unity_versions = ["2021.3.11f1"]`, `player.backend = il2cpp`, `abi = arm64-v8a`.

```toml
[runtime]
UA_UNITY_ARGS     = "-job-worker-count 1"
UA_GFX_JOBS       = "legacy"
UA_AUDIO_RATE     = "24000"
UA_PRESENT_THREAD = "1"

[runtime_lowmem]
UA_RENDER_RAM  = "1024"
UA_RENDER_SIZE = "480x360"
```

Ponteiro (para o único ponto que só aceita toque, a escolha de personagem):

```
UA_POINTER=touch  UA_POINTER_MOVE=rstick  UA_POINTER_BUTTONS=r2:left  UA_POINTER_TOGGLE=r3  UA_POINTER_HIDE=3
```

Release: `ua_host64` (3,7 MB, sha256 `d543cdd097b77108a8abb965c754ac471baeb0a7e3c144706ae2612729115514`),
`setup/pmu` (13,1 MB, aarch64 estático), `patchscript`, licenças, `relayout/`. Sem arquivos do jogo.

## 6. Correções no runtime (candidatas a upstream)

1. **`runtime/jni/fakejni.c`** — `method_find` fazia `strcmp` exato na assinatura JNI. As chamadas
   via `AndroidJavaClass`/`AndroidJavaObject` chegam com ponto no nome
   (`Lcom.unity3d.player.UnityPlayerActivity;`), com subtipo concreto no lugar de `Activity`/`Context`
   e com retorno genérico `Ljava/lang/Object;`. Resultado: placeholder e `null` para
   `PlayGamesSdk.initialize`, `PlayGames.getGamesSignInClient`, `BillingClient.newBuilder`.
   Correção: fallback `method_sig_compat` — normaliza `.` → `/`, aceita subtipo de parâmetro
   (`class_is_sub`) e aceita `Ljava/lang/Object;` como retorno genérico.
2. **`runtime/jni/up_services.c`** — shim de Google Mobile Ads (`MobileAds`, `RequestConfiguration`,
   `RequestConfiguration$Builder`, `InitializationStatus`, `OnInitializationCompleteListener`),
   disparando `onInitializationComplete` no listener.
3. **`runtime/jni/test/test_unityplayer.c`** — casos para as assinaturas acima:
   `PASSED: 0 failure(s) in 8 Unity version shapes`.
4. Build aarch64: `runtime/build.sh` com `TESTS=1` (~19 min sob QEMU); loader OK, shims android
   `0 failure(s)`.

## 7. O que o rig já provou

- Setup: 8–10 s, 275 MB instalados; `lib/` com `libil2cpp.so`, `libmain.so`, `libunity.so`;
  o launcher detecta "Vulkan, GLES3, GLES2" e usa GLES (o player não oferece Vulkan).
- Fluxo completo, dirigido por `input.req`: `LOADING ...` → título → `LOCAL` → `CAMPAIGN` →
  `NEW GAME` → `NORMAL` → escolha de personagem (KING) → fase com diálogo
  `HEY BUDDY, IS THERE A REPAIR SHOP?`
- 1518 frames em 170 s (~9 fps no llvmpipe, não representa o hardware); RSS 422–645 MB;
  reensaio com teto de 950 MB (cgroup, 2 núcleos) sem OOM. Áudio com pico em −0,6 dBFS.
- Saves e prefs gravam em `data/` (`shared_prefs/`, `external/SaveGame.dat`).

Sintomas que **não** são bug do port:

- `FileNotFoundException` do `patch.37.….obb` — o jogo procura o OBB de patch, que não existe.
- `The referenced script on this Behaviour (Game Object 'Google') is missing!` — MonoBehaviour do
  plugin GPGS; só importa se mexer em achievements.
- Screenshot preto em 720x480: o jogo troca a superfície (`window surface replaced by 1280x720`).
  Rodar com `ANDROID_WINDOW_SIZE=1280x720`.
- "learning run" do setup morre com `libSDL2-2.0.so.0: cannot open shared object file` — o container
  de setup não tem SDL2; o rig tem.

## 8. Input (medido no rig)

- `start` confirma nos menus; `a`, `b` e `select` não confirmam nada.
- D-pad navega (muda o destaque).
- A escolha de personagem **não fecha só com pad**: o original exige toque na carta. Resolvido com
  ponteiro no analógico direito + `R2` como clique.
- Dentro da fase o pad é lido direto (`right` por 3 s deslocou a câmera/personagem).

## 9. Armadilhas

- `docker` direto dá *permission denied* nesta máquina: use `sg docker -c "<comando>"`.
- `pmu port package` lê `port.build.json`, **não** o `port.toml`. Editar só o `.toml` não muda o
  release: rode `pmu port new <dir> --config port.toml --force` antes.
- `REHEARSE_AARCH64_ONLY=1` falha em rota `apk` por definição (a checagem é dos routes convertidos);
  não use aqui.
- `EMU_HOSTBIN` não pode ser o mesmo diretório de `EMU_ROOT` (`cp → "same file"`, sai 1).
- Em `tools/emu`, `/zip` é read-only e `emuroot/data` é symlink para ele: apague o symlink e crie
  `data/` real para testar gravação de save.
- Ao reensaiar no mesmo `work/`, os arquivos ficam `root` (container): `sudo chown -R` ou `sudo rm -rf`
  antes do próximo ensaio.
- Ler screenshot sem visão: `tesseract img.png - --psm 7` e
  `magick shot.ppm -format '%[fx:mean] %k' info:` para saber se o frame está vazio.
- Atualizar este documento por substituição de seção, nunca com `sed`.

## 10. Pendências

1. **Teste no R36S físico**: `99vidas.zip` em `roms/ports/`, `.xapk` em `ports/99vidas/gamedata/`,
   conferir analógico direito + R2 na escolha de personagem e medir fps no RK3326/Mali-G31.
2. `screenshot.png` (4:3, ≥640x480, via `shot.req`) e `cover.png`.
3. Fechar os 4 avisos de submissão: `[controls]`, `port.store`, `screenshot.png`, `cover.png`.

## 12. Caminhos alternativos (se a rota apk não fechar no hardware)

1. **Teto de fps**: na rota `apk` o padrão é `UA_FRAME_RATE=android`, e player **2021.1+** sem
   `targetFrameRate` renderiza a **30 fps**. Antes de qualquer mudança de rota, testar
   `UA_FRAME_RATE=60` (ou `desktop`) — é o ajuste mais barato e pode dobrar o teto.
2. **Rota A com a build Linux da Steam** (R$ 29,99, plataforma Linux confirmada): o build de PC
   deste jogo é **Unity 2017.4.8f1, Mono** (`Managed/Assembly-CSharp.dll` presente) — a mesma
   família do Cuphead, que é o caso mais bem documentado do toolkit (55–60 fps em handheld). Vantagem
   estrutural: a Steam **continua vendendo**, então o port deixa de depender de um app fora de loja.
   Build Linux traz shaders OpenGL, sem tradução de D3D11.
3. **Rota C (Mono → IL2CPP arm64)**: mesmo dado da Steam, código compilado para arm64 no PC do
   porter (exige o editor 2017.4.8f1). Só se a rota A esbarrar no player ARM64.
4. **Rota E (box64)**: boota, mas ~metade do fps; num RK3326 provavelmente abaixo de 30. Último recurso.
5. **Autorização da QUByte**: jogo gratuito nas duas lojas e estúdio brasileiro; um pedido formal pode
   liberar a distribuição do casco e, no limite, a hospedagem do build Android.

A demo da Steam (app 707840, depot Linux 707843) serve para **testar a conversão de bundles Linux da
rota A** antes de comprar o jogo inteiro — não serve para a rota apk.

## 11. Caminhos

```
/mnt/e/99vidas/99vidas-1-0-6.apk        APK base (sem conteúdo)
/mnt/e/99vidas/<pacote xapk do jogo>    APK + OBB (226 MB, com o jogo)
/mnt/e/99vidas/port/                    port.toml, launcher 99Vidas.sh, setup, port.env
/mnt/e/99vidas/port/out/99vidas.zip     release PortMaster (8,0 MB)
/mnt/e/99vidas/work/99vidas/            ensaio: roms/, emuroot/, launch1.log
/home/paulor/.hermes/cache/scratch/pmunity-full/   toolkit + pmu + imagens Docker
```
