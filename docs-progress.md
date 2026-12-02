# 99Vidas → R36S — progresso do port

Atualizado em 2026-12-02 (17:47 America/Campo_Grande). Autor: Hermes (sessão CLI, perfil default).

## Resumo em uma linha

Port **funcional e empacotado**: release `99vidas.zip` (17:35) com metadados, ponteiro no analógico
direito e ajustes de lowmem; no rig o jogo passa do `LOADING ...`, chega ao título, menu, campanha,
escolha de personagem e fase. Falta só o teste no R36S e a captura de `screenshot.png`/`cover.png`
para submeter ao PortMaster.

## 1. Objetivo

Portar/recompilar **99Vidas Definitive Edition** para o R36S (RK3326, Cortex-A35, Mali-G31 MP2, 1 GB,
640x480, ArkOS/dArkOS), aproveitando ferramentas de REA e o toolkit PortMaster Unity.

## 2. O que o jogo é (medido no disco, não deduzido)

### Build de PC (o que o dono tinha)

- Fonte: `/mnt/e/99vidas/99Vidas.Definitive.Edition-PLAZA/plaza-99vidas.definitive.edition.iso`
  (763.396.096 bytes, UDF, "99Vidas Definitive Edition").
- Instalador: Inno Setup 5.5.0 + payload **FreeArc** (`setup-1.bin`, `unarc.dll`).
  `innoextract` lista mas não extrai; instalado com Wine + Xvfb:
  `xvfb-run -a -s "-screen 0 1024x768x24" wine setup.exe /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP- /DIR='Z:\mnt\e\99vidas\game64'`
- Resultado: `/mnt/e/99vidas/game64` (517 MB), 99VidasGame.exe + UnityPlayer.dll.
- **Motor: Unity 2017.4.8f1, Mono, .NET 3.5** (`mscorlib` 2.0.0.0), builds x86 e x64.
- Plugins nativos x86/x64 (não existem em ARM): `CSteamworks.dll`, `steam_api64.dll`,
  `DS4InputBridge.dll`, `XInputInterface.dll`. Rede: Photon3Unity3D (111 arquivos a usam).
- Conteúdo: `99VidasGame_Data/StreamingAssets/Steam/Win64/` = 360 MB em **82 bundles UnityFS**
  (`levels/`, `scenes/`, `res/materials/`, `res/players`, `audiobanks`…).
- `levels/level01` (11,5 MB): 1941 GameObjects, 678 meshes, 163 Texture2D, 45 AudioClips, 10 Shaders,
  sprites via 2D Toolkit (tk2d). Fase 1 ocupa ~**130 MB em RGBA32** (precisa ASTC para caber em 1 GB).
- Formatos de textura na fase 1: 142 RGBA32, 8 DXT5, 7 Alpha8, 3 RGB24, 3 DXT1.
- Shaders: só blobs **Direct3D 11** (build Windows).
- **80 dos 82 bundles são multi-nó** (`CAB-xxx` + `CAB-xxx.resS`/`.resource`).

### Fonte de código

- Decompilado com `ilspycmd 11.2.0.10050` (`~/.dotnet/tools`) em
  `/mnt/e/99vidas/re/Assembly-CSharp`: **1025 arquivos .cs, 152.755 linhas**.
- Núcleo de gameplay: `NormalPlayerController` (5406 linhas), `BossController`, `BigBossController`,
  `Enemy` (1430), `StageController`, `ScenarioLoop`; plataforma/input: `Platform/WinGenericPlatform.cs`,
  `Platform/GenericJoystickInput.cs`, `PlatformEnvironment.cs` (`WinSteamPlatform.Create()` na linha 117).
- Cena/carregamento: `GameResourcesManager.LoadScene()` lê `PlatformEnvironment.GetInternalAOCPath() +
  "Scenes/<nome>"` e `res/<path>` (bundle por fase, via `AssetBundle.LoadFromMemory`).
- Assets extraíveis: UnityPy 1.25.4 lê os bundles e exporta sprite/áudio; exemplo salvo em
  `/mnt/e/99vidas/re/assets/atlas1.png` (1024x1024 RGBA).

### Build Android do jogo (o que o dono baixou depois)

- Base: `/mnt/e/99vidas/99vidas-1-0-6.apk` (49,7 MB) — `com.qubyte.mobile.novenovevidas`, v1.0.6
  (versionCode 37), minSdk 22/targetSdk 31, **Unity 2021.3.11f1, IL2CPP, arm64-v8a + armeabi-v7a**.
- Essa base **não tem conteúdo**: `assets/bin/Data/data.unity3d` = 976 KB (só managers + GUI/fontes), sem
  StreamingAssets, sem níveis.
- Pacote completo: `/mnt/e/99vidas/99Vidas_1.0.6_APKPure.xapk` (226 MB) com
  `Android/obb/com.qubyte.mobile.novenovevidas/main.37.com.qubyte.mobile.novenovevidas.obb` (176 MB).
- O OBB tem o jogo inteiro: `assets/bin/Data/data.unity3d` (134 MB) + 19 `sharedassetsN.resource`;
  `unity_obb_guid` = `aa6c8a15-6aa4-4538-a056-df59fb6ef2d8` (igual ao `assets/unity_obb_guid` do APK).
- Conteúdo do OBB (UnityPy): 35.350 GameObjects, 1096 Texture2D, 5554 meshes; cenas do build:
  `LaunchGameScene, Intro, TitleScreen, OnlineLobby, Tutorial, Splashes, CharacterSelect,
  LevelSelectScreen, LevelTransitionScreen, Level01..Level08`.
- Input no build mobile: `TouchJoystickInput`, `MobileAnalogic`, `VariableJoystick`, mas também
  `GenericJoystickInput` e `GetJoystickNames` → há chance de o controle do R36S ser reconhecido como
  joystick Unity.
- SDKs que o shim neutraliza: Google Play Games v2 (sign-in falha como num celular sem Play Games),
  AdMob (`MobileAds` → placeholder), Billing (responde `BILLING_UNAVAILABLE`).

## 3. Rotas avaliadas e veredito

| rota | veredito | evidência |
|---|---|---|
| recomp estático (rexglue/XenonRecomp) | **não se aplica** | alvo PowerPC Xbox 360; aqui é Unity x86 fechado |
| reimplementar o C# num motor próprio | viável em teoria, meses | 152.755 linhas dependentes de UnityEngine |
| box64 + Wine (build x86) | **descartada com medida** | 879 MB RSS no PC sob Wine e crash pós-init D3D11; R36S tem 1 GB no total |
| **mono-arm64** (dado de PC no player Android + Mono aarch64) | viável, **bloqueada** | `pmu port check` recomendou; 80/82 bundles recusados pelo conversor (§5) |
| **apk** (build Android do próprio jogo) | **rota escolhida** | `pmu port check` no XAPK: `[yes] apk`, sem doadores, nada convertido |

Precedente que sustenta a rota apk: o port do **Cuphead** usa a mesma técnica (player Android do Unity
rodando nativo via libhybris) e roda ~30 fps no R36S.

## 4. Ambiente montado (tudo instalado nesta máquina)

- `innoextract` (dnf), `wine 11.22`, `xvfb-run`.
- **Docker**: `moby-engine 29.9.3` + serviço ativo + usuário no grupo `docker`; `qemu-user-static` com
  `qemu-aarch64` no binfmt (containers `--platform linux/arm64` funcionam).
- **Rust** (`rustup` 1.100.1) e **.NET 8 SDK** em `~/.dotnet` (+ `ilspycmd` global).
- **UnityPy 1.25.4** em `/home/paulor/.hermes/cache/scratch/venv-unity`.
- Toolkit `wild1walker/portmaster-unity` em `/home/paulor/.hermes/cache/scratch/pmunity-full`
  (com submódulo libhybris). Symlink criado: `/mnt/e/99vidas/portmaster-unity` → esse checkout.
- `pmu` **nativo x86_64** compilado: `setup-rs/target/release/pmu` (15 MB, `cargo build --release -p pmu`,
  1m00s). Serve para `version`, `port check`, `port new`, `diagnose`.
- Imagens Docker arm64 construídas (necessárias para `port package`):
  1. `ua-port-rehearse` ← `tools/port/rehearse/Dockerfile`
  2. `ua-rust` ← `setup-rs/docker/Dockerfile` (precisa de `setup-rs/docker/7zzs.aarch64`)
  3. `ua-rust` (mesma tag) ← `setup-rs/docker/Dockerfile.gcc10`
  4. `ua-build-arm64` (construída pelo próprio `port package`/`runtime/build.sh`)
- `7zzs.aarch64` obtido do **PortMaster-GUI** release (`PortMaster.zip` → `PortMaster/7zzs.aarch64`);
  o `PortMaster.zip` do repositório `PortMaster-New` **não** traz esse binário.

Comandos-chave usados:

```bash
# análise (sem Docker)
DOTNET=$HOME/.dotnet/dotnet pmu version /mnt/e/99vidas/game64/99VidasGame_Data
DOTNET=$HOME/.dotnet/dotnet pmu port check /mnt/e/99vidas/99Vidas_1.0.6_APKPure.xapk
DOTNET=$HOME/.dotnet/dotnet pmu diagnose /mnt/e/99vidas/work/99vidas/emuroot/run.log

# port + release
pmu port new 99vidas --data /mnt/e/99vidas/99Vidas_1.0.6_APKPure.xapk --route apk --out /mnt/e/99vidas/port
pmu port package /mnt/e/99vidas/port --out /mnt/e/99vidas/port/out

# ensaio (setup + rig emulado)
PM_7ZZ=<repo>/setup-rs/docker/7zzs.aarch64 \
  tools/port/rehearse.sh /mnt/e/99vidas/port/out/99vidas.zip \
  /mnt/e/99vidas/99Vidas_1.0.6_APKPure.xapk /mnt/e/99vidas/work/99vidas 180
```

## 5. Bloqueio da rota mono-arm64 (registrado para o upstream)

`pmu port check /mnt/e/99vidas/game64` → rota `mono-arm64`, doadores `2017.4.8f1` e o aviso
"82 StreamingAssets bundle(s) UnityPy cannot open … they stay as they are".

Causa isolada com sonda Rust própria (`/tmp/probe`, crate `unityfs` do próprio toolkit):

```
ERR levels/level01 ==> expected one serialized file in the bundle, found 2
```

Contagem: **80 bundles com >1 nó** (`CAB` + `CAB.resS`), 2 com um nó, 1 arquivo não-bundle (um PNG que caiu
na pasta por engano). O UnityPy abre todos; quem recusa é o `DataFile` do pmu (o crate já tem
`BundleFiles`, que aceita vários serializados). Efeito prático: shader/textura/áudio dentro desses bundles
não são convertidos (shader D3D11 em GLES = magenta ou nada).

Ações: (a) abrir issue no `portmaster-unity` com esse repro; (b) alternativa sem esperar: prepass em
Python (UnityPy + `pmhlslcc`) convertendo shader/textura dentro dos bundles.

## 6. Port gerado e release

- Esqueleto: `/mnt/e/99vidas/port` (`port.toml`, launcher `99vidas.sh`, `port.env`, `setup.txt`,
  `gameinfo.xml`, `package.sh`). Config: rota `apk`, `package com.qubyte.mobile.novenovevidas`,
  `unity_versions = ["2021.3.11f1"]`, `player.backend = il2cpp`, `abi = arm64-v8a`.
- Release: **`/mnt/e/99vidas/port/out/99vidas.zip` (8,0 MB)** com `ua_host64` (3,7 MB),
  `setup/pmu` (13,1 MB, aarch64 estático), `setup/patchscript`, licenças, `relayout/`. Sem arquivos de
  jogo, como o PortMaster exige.
- Faltam para submissão: porter, desc, genres, developer/publisher/release_date, thanks, controls,
  screenshot e cover (o `pmu` lista isso; não é erro).

## 7. Ensaio (o que já foi provado)

`tools/port/rehearse.sh` roda o setup num container aarch64 e depois o jogo num rig emulado (QEMU +
llvmpipe), com screenshots e captura de áudio.

- **Setup: OK.** 8 s, 275 MB instalados, `lib/` com `libil2cpp.so`, `libmain.so`, `libunity.so`; o
  launcher detecta "graphics APIs Vulkan, GLES3, GLES2 (Vulkan não é oferecido: o player usa GLES)".
- Aviso inofensivo: o "learning run" dentro do container de setup morre com
  `libSDL2-2.0.so.0: cannot open shared object file` (o container do setup não tem SDL2; o rig tem).
- **Rig: o jogo abre.** 1518 frames em 170 s (~9 fps, llvmpipe), Unity 2021.3.11f1, IL2CPP carregado,
  cenas com os scripts do jogo (`LobbyController`, `InGameGUI`, `LevelSelectController`,
  `ComboShopController`…), RSS 422 MB. Única exceção: `FileNotFoundException` do **patch** OBB
  (`patch.37.….obb`) — normal, o jogo procura o OBB de patch.
- **Screenshots pretos em 720x480** eram artefato: o jogo troca a superfície para **1280x720**
  (`egl_glue: window surface replaced by a 1280x720 pbuffer`). Rodando com
  `ANDROID_WINDOW_SIZE=1280x720` o frame aparece.
- Conteúdo do frame: tela preta + texto no canto inferior direito (~380x24 px em 792,630). OCR
  (`tesseract`) leu **"LOADING ..."**; os pontinhos animam (largura da caixa varia 345→380 px) e o único
  outro pixel que muda entre frames é o cursor do pointer (6x6 em 1190,648).
- Testes descartados como causa: `data/` gravável (recriei `emuroot/data` como diretório real),
  rede liberada (`EMU_NET=1`; nenhum request HTTP no log), toques (`UA_POINTER=touch` + taps),
  OBB ausente/incompleto (GUIDs batem e o OBB tem o conteúdo).
- `pmu diagnose` no run.log: "no known symptom in 1 files (1712 lines): a new failure".

### Estado atual (atualizado em 2026-12-02 14:53)

1. **Confirmação do travamento no run de 900 s:** `shot-1.ppm` (300 s), `shot-2.ppm` (600 s) e `shot-3.ppm` (880 s) permaneceram idênticos em `LOADING ...` (`0.00522461`–`0.0053418`, 2 cores), descartando lentidão pura.
2. **Causa raiz isolada (`run.log` + `fakejni.c` + `up_services.c` + `LaunchGameController.cs`):**
   - `fakejni.c` fazia `strcmp` exato na assinatura JNI. Chamadas via `AndroidJavaClass`/`AndroidJavaObject` do Unity usam nomes com ponto (`Lcom.unity3d.player.UnityPlayerActivity;`), subtipo concreto no lugar de `Activity`/`Context`, e retorno genérico `Ljava/lang/Object;`. Por isso `PlayGamesSdk.initialize`, `PlayGames.getGamesSignInClient` e `BillingClient.newBuilder` caíam em placeholder e retornavam `null`.
   - `up_services.c` não tinha shim para `com/google/android/gms/ads/MobileAds`, `RequestConfiguration`, `RequestConfiguration$Builder`, `InitializationStatus` e `OnInitializationCompleteListener`.
3. **Correções já aplicadas no disco e testadas nativamente (faltam apenas build aarch64 + rehearse no Docker):**
   - `portmaster-unity/runtime/jni/fakejni.c`: adicionado fallback `method_sig_compat` em `method_find` (normaliza `.` → `/`, aceita subtipos de parâmetros via `class_is_sub`, e aceita `Ljava/lang/Object;` como retorno genérico).
   - `portmaster-unity/runtime/jni/up_services.c`: adicionado shim básico de Google Mobile Ads (disparando `onInitializationComplete` no listener).
   - `portmaster-unity/runtime/jni/test/test_unityplayer.c`: adicionados testes para assinaturas `UnityPlayerActivity`/`.`/`Object` e `MobileAds`; `test_unityplayer` compilado e aprovado nativamente (`PASSED: 0 failure(s) in 8 Unity version shapes`).
   - `/mnt/e/99vidas/port/port.toml`: metadados preenchidos (`title`, `porter`, `desc`, `inst`, `genres`, `availability`, `thanks`, `developer`, `publisher`, `release_date`, `genre`, `url`, `description`).

## 8. Sessão de 2026-12-02 (14:55–16:40) — o que foi feito e medido

### 8.1 Build aarch64 do runtime (feito)

`sudo` e `sg docker` funcionam nesta máquina; o usuário **não** está no grupo `docker` na sessão
(`docker` direto dá *permission denied* — use `sg docker -c "..."`).

```bash
cd /home/paulor/.hermes/cache/scratch/pmunity-full/runtime && TESTS=1 ./build.sh
```

- loader OK; shims android "0 failure(s)"; fake JNI `PASSED: 0 failure(s) in 8 Unity version shapes`.
- `runtime/host/out/arm64/ua_host` regerado (15:14). Build leva ~19 min sob QEMU.

### 8.2 Release reempacotado (feito)

```bash
DOTNET=$HOME/.dotnet/dotnet sg docker -c "DOTNET=$HOME/.dotnet/dotnet \
  $HOME/.hermes/cache/scratch/pmunity-full/setup-rs/target/release/pmu \
  port package /mnt/e/99vidas/port --out /mnt/e/99vidas/port/out"
```

- `/mnt/e/99vidas/port/out/99vidas.zip` (8,0 MB). `ua_host64` dentro do zip é byte-idêntico ao recém
  compilado: sha256 `d543cdd097b77108a8abb965c754ac471baeb0a7e3c144706ae2612729115514`.

### 8.3 Ensaios (feito) — o jogo passa do LOADING

- Ensaio de 900 s (`rehearse.sh`, `ANDROID_WINDOW_SIZE=1280x720`): `Play Games: a sign-in client made`,
  `Play Billing: a client made` no log — os placeholders de `PlayGamesSdk.initialize` /
  `BillingClient.newBuilder` sumiram. `MOBILE ADS` continua em placeholder (inofensivo).
- `shot` em 4 pontos: título em ~225 s, cena de intro em ~585 s, título de novo em ~900 s (modo atração).
- Ensaio dirigido de 1800 s (`tools/emu/emu.sh` + `UA_POINTER=touch`, input por `input.req`): o fluxo
  completo foi alcançado clicando na UI —
  **TOUCH TO START → LOCAL → CAMPAIGN → NEW GAME → NORMAL → escolha de personagem (KING) →
  cena de fase** com diálogo `HEY BUDDY, IS THERE A REPAIR SHOP?`.
- Capturas: `/mnt/e/99vidas/work/final/{title,menu,local,campaign,difficulty,charselect,level1,level2}.ppm`.
- Áudio: pico −0,6 dBFS, som em 809 de 937 s. RSS 620–645 MB (ver `[runtime_lowmem]` no R36S).

### 8.4 Achados novos (importantes)

1. **`pmu port package` não lê o `port.toml`.** Ele monta `port.json`/`gameinfo.xml` a partir de
   `port.build.json` (chave `config`, `"made_by": "pmu port new"`), que está com os metadados vazios.
   Por isso o zip saiu com `"porter": []`, `desc` genérica, sem genres/developer/publisher/release_date
   — apesar do `port.toml` preenchido. Sincronizar antes do release: ou `pmu port new <dir> --force`
   (regenera do `port.toml`; conferir diff do launcher) ou editar o `config` do `port.build.json`.
2. **`data/` read-only é artefato do rig, não bug do port.** `tools/emu` monta `/zip` read-only e
   symlinka tudo em `/emu`; com `data/` real e gravável o `ua_host` criou `cache/`, `external/`,
   `files/`, `shared_prefs/` e o jogo persistiu prefs + `external/SaveGame.dat`.
3. **Armadilha do rig:** `EMU_HOSTBIN` não pode ser o mesmo diretório de `EMU_ROOT`
   (`cp /hostbin/ua_host ./ua_host` → "same file", sai 1). Use um subdir, ex.: `work/drive2/bin`.
4. Warning ao confirmar personagem: `The referenced script on this Behaviour (Game Object 'Google')
   is missing!` — MonoBehaviour do plugin GPGS; não impediu nada, mas anotar se mexer em achievements.
5. No rig, `fps` 0,5–2 (llvmpipe + QEMU, 16 núcleos saturados). Não é indicador do R36S.

### 8.5 Input: pad vs toque (medido, 16:40–16:55)

Testado no rig com `UA_POINTER=touch` ativo, pressionando só o pad:

- **`start` confirma** (título → menu principal → LOCAL → CAMPAIGN → NEW GAME → DIFFICULTY → ficha do
  personagem). `a`, `b` e `select` **não** confirmam nada.
- **dpad navega** (seta muda o destaque: ~4% dos pixels).
- **A tela de escolha de personagem não fecha só com pad.** Nela só o clique/toque na carta do
  personagem revela o diálogo `CONFIRM?`; depois `start` segue para a fase. É o único ponto do fluxo
  que exige toque.
- Dentro da fase o pad é lido: `right` por 3 s deslocou ~21% dos pixels (câmera/personagem andou).
- Consequência para o R36S (sem tela sensível): ou `UA_POINTER=touch` no `port.env` (dpad vira cursor,
  2 botões clicam) — mas isso tira o dpad do gameplay —, ou `UA_KEYMAP`/`UA_POINTER_CLICK` fazendo um
  botão do pad disparar o clique na posição do cursor só onde a UI exige. **Decidir com o console na mão.**

### 8.6 Pendências e atualizações (atualizado em 2026-12-02 17:34)

1. **[FEITO] Clique da escolha de personagem sem sacrificar o pad:** configurado em `port.toml` → `port.env`:
   - `UA_POINTER = "touch"`, `UA_POINTER_MOVE = "rstick"`, `UA_POINTER_BUTTONS = "r2:left"`, `UA_POINTER_TOGGLE = "r3"`, `UA_POINTER_HIDE = "3"`.
   - D-Pad, analógico esquerdo, A/B/X/Y, L1/R1 e Start ficam livres para menus e gameplay; o analógico direito + R2 fazem o clique na carta do personagem (R3 alterna o ponteiro).
2. **[FEITO] Otimizações para R36S (RK3326, 1 GB RAM) em `port.toml` → `port.env`:**
   - `[runtime]`: `UA_UNITY_ARGS = "-job-worker-count 1"`, `UA_GFX_JOBS = "legacy"`, `UA_AUDIO_RATE = "24000"`, `UA_PRESENT_THREAD = "1"`.
   - `[runtime_lowmem]`: `UA_RENDER_RAM = "1024"`, `UA_RENDER_SIZE = "480x360"`.
3. **[FEITO] Metadados sincronizados:** `pmu port new 99vidas --config /mnt/e/99vidas/port/port.toml --out /mnt/e/99vidas/port --force` atualizou `port.build.json`, `99Vidas.sh`, `99vidas/port.env`, `99vidas/port.json` e `99vidas/gameinfo.xml`.
4. **[FEITO] `pmu diagnose` no `run.log` do ensaio anterior:** `"no known symptom in 1 files (1720 lines): a new failure"`.
5. **[FEITO em 17:35–17:46] Release reempacotado e reensaiado:**
   - `pmu port package` (via `sg docker`) gerou `/mnt/e/99vidas/port/out/99vidas.zip` (8,0 MB, 17:35)
     com os metadados novos: `title 99Vidas`, `porter [paulor]`, `genres [action, arcade]`,
     `availability full`, desc/inst reais, `gameinfo.xml` com QUByte/data/genre; `ua_host64` com o
     mesmo sha256 `d543cdd0…5514`.
   - Avisos de submissão caíram de 11 para **4**: falta `[controls]`, `port.store`, `screenshot.png`,
     `cover.png` (os dois últimos exigem captura no console).
   - `port.env` do zip já traz o novo esquema de ponteiro: o rig logou
     `pointer mode (touch events): move with rstick, 1 buttons, speed 864 px/s, cursor drawn, toggle button set`
     — ou seja, `[runtime]`/`[runtime_lowmem]` do `port.toml` chegam ao jogo.
   - Reensaio em `work/99vidas2` (480 s): setup **10 s**, 275 MB instalados; jogo abre, chega ao
     título (`TOUCH TO START`) e roda a intro ("TRY AND STOP…"); áudio pico −0,9 dBFS em 394/480 s.
6. **[PENDENTE NO CONSOLE]** Testar no R36S (`/roms/ports/99vidas.zip` + `.xapk` em
   `ports/99vidas/gamedata/`), validar analógico direito + R2 para o clique na escolha de personagem,
   e gerar `screenshot.png` (4:3, ≥640x480 via `shot.req`) e `cover.png` para fechar a submissão.

## 9. Armadilhas já pagas (para não repetir)

- **Publicação (0.0.1):** repo privado `CloudP4bbs/R36Vidas` (`https://github.com/CloudP4bbs/R36Vidas`,
  branch `main`, tag `v0.0.1`), só casco + `out/99vidas.zip`; nenhum arquivo do jogo. O token
  fine-grained em `~/.secrets` **não** cria repo (`403 Resource not accessible by personal access
  token`): o caminho que funciona é `gh auth login --web` (device flow, precisa de PTY e de alguém
  digitando o código em github.com/login/device). Ao montar o repo, lembrar do launcher `99Vidas.sh`
  (nome com maiúscula, gerado pelo `pmu port new`) — ele não está em `.port_files` como origem.

- `port package` reconstrói o `pmu` aarch64 no Docker: sem as imagens na ordem do §4 ele morre em
  `No such image: ua-rust:latest` (o `ua-rust` tem `FROM ua-port-rehearse`: construir a base primeiro).
- `REHEARSE_AARCH64_ONLY=1` falha na rota `apk` por definição: `AARCH64_ROUTES = ["mono-arm64",
  "il2cpp-arm64"]`; a mensagem ("says PORT_ROUTE=apk") parece erro mas é a checagem de release 64-bit
  dos routes convertidos. Em port de APK, não use.
- Em `tools/emu`, `/zip` é montado **read-only** e `emuroot/data` é symlink para lá: para testar jogo que
  grava save/prefs, apague o symlink e crie `emuroot/data` como diretório real.
- Screenshot preto com jogo vivo = tamanho de janela errado. Procure no log
  `window surface replaced by WxH` e rode com `ANDROID_WINDOW_SIZE=WxH`.
- Ler texto de screenshot sem visão: `tesseract img.png - --psm 7`, e `magick shot.ppm -format
  '%[fx:mean] %k' info:` para saber se o frame está vazio.
- Esta máquina: `docker` direto dá *permission denied* (o usuário não está no grupo na sessão atual).
  Use `sg docker -c "<comando>"`; `sudo` é NOPASSWD.
- `tools/emu/emu.sh` precisa de `EMU_HOSTBIN` **diferente** de `EMU_ROOT`, senão
  `cp /hostbin/ua_host ./ua_host` falha com "same file" e o run sai 1 sem mensagem útil.
- Dirigir o jogo no rig: escreva `input.req` (**renomeando** um `.tmp` para o lugar) no `EMU_ROOT` com
  `"<s>:ptr=<x>/<y> <s+1>:a~1.5"` — clique na UI uGUI do jogo só funciona em modo pointer
  (`UA_POINTER=touch`) e não com dpad/A do pad. `shot.req` gera `shot-N.ppm`.
- Ao reensaiar no mesmo `work/`, arquivos em `roms/ports/...` e `data/` ficam `root` (container): limpe
  com `sudo chown -R paulor:docker <work>` / `sudo rm -rf`, senão o `rehearse.sh` aborta com
  "Permissão negada".
- Atualize este `progress.md` com **append/substituição de seção**, nunca com `sed` (lição da sessão
  anterior).

## 10. Caminhos úteis

```
/mnt/e/99vidas/99Vidas.Definitive.Edition-PLAZA/   ISO do repack (Windows)
/mnt/e/99vidas/game64/                             build de PC instalado (517 MB)
/mnt/e/99vidas/re/Assembly-CSharp/                 fonte decompilado (1025 .cs)
/mnt/e/99vidas/re/assets/                          sprites exportados (amostra)
/mnt/e/99vidas/99vidas-1-0-6.apk                   APK base (sem conteúdo)
/mnt/e/99vidas/99Vidas_1.0.6_APKPure.xapk          APK + OBB (226 MB, com o jogo)
/mnt/e/99vidas/port/                               port (port.toml, launcher, setup)
/mnt/e/99vidas/port/out/99vidas.zip                release PortMaster (8,0 MB)
/mnt/e/99vidas/work/99vidas/                       ensaio: roms/, emuroot/, earlier/, launch1.log
/home/paulor/.hermes/cache/scratch/pmunity-full/   toolkit portmaster-unity + pmu nativo + imagens
```

## 11. Decisões pendentes do dono

- R36S em mãos? firmware (ArkOS/dArkOS/muOS) e se é 64-bit — é o teste final.
- 99Vidas na Steam (licença)? A build Linux/macOS muda a rota mono-arm64 (sem tradução HLSLcc).
- Atacar o bloqueio dos bundles: abrir issue no upstream + prepass em Python (recomendado) ou só uma das
  duas coisas.
