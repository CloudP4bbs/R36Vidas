# Notas técnicas

Como o port foi feito e por que cada ajuste existe. Tudo aqui é reproduzível a partir de uma cópia
**legal** do 99Vidas (Steam App `557040`, build Windows ou Linux, Unity 2017.4.8f1): nenhum arquivo
do jogo é distribuído.

## 1. Rota `mono-arm64` (portmaster-unity)

- `pmu port check/ new` sobre os dados da build de PC (Unity 2017.4.8f1, Mono 4.x). A build
  Windows é a principal; a build Linux (depot 557043, `99VidasGame.x86_64`) tem os mesmos dados em
  outra árvore e também funciona.
- O jogo é convertido no aparelho: `pmu convert` (shaders D3D11→GLES3 via `pmhlslcc` na build
  Windows, shaders OpenGL Core→GLES3 na build Linux; texturas, settings, áudio) e empacotado com
  `pmu android-data` (APK + dados). O `convert.json` pede `shaders.from = ["d3d11", "glcore"]`;
  cada build só tem os seus.
- **Donors**: o Unity não tem player arm64 no 2017.4.8f1; usamos players do 2017.4.40f1
  (`pmu player fetch 2017.4.40f1 --backend il2cpp --abi arm64-v8a --managed` e
  `--backend mono --abi armeabi-v7a`), montados como APKs doadores e usados pelo `pmu player donor`.
- `ua_host` (aarch64) roda o player Android 64-bit do Unity direto no Linux do handheld.

## 2. Conversor: `binding info disagrees with the parsed form`

Sintoma: ~140 variantes de shader puladas (`Sprites/Default`, `Particles/Additive (Soft)`,
`Hidden/Amplify Color/*`, `Standard`…). Resultado no jogo: inimigos invisíveis, fumaça do carro e
fumaça de entrada ausentes, etc.

Causa: antes do serializer 2018.2 (`PACKED_TEXTURE_FROM = 201802150`) o binding de textura guarda
`dim | (samplerIndex << 8)` em `extra[0]` (e `extra[1]` = flags). `Binding::dim()` e
`Binding::sampler()` liam `extra[0]` / `extra[1]` crus → `dim` = 258 em vez de 2 e o
`check_parsed_form` (em `crates/convert/src/steps/d3d11.rs`) descartava a variante.

Correção (`converter/bindings-2017-dim-sampler.patch`, em `setup-rs/crates/shaderx/src/bindings.rs`):

```rust
// ramo !packed (pré-2018.2)
dim()     -> self.extra[0] & 0xff
sampler() -> self.extra[0] >> 8
```

Depois: 338/341 shaders, 935 programas; restam 3 avisos inofensivos (`Hidden/BlitToDepth_MSAA`
`textureSamples()`, `UI/Default Font` sem programas D3D11, 1 variante rara de `Standard`).
Rebuild do `pmu`: `bash setup-rs/tools/build_pmu.sh tools/port/out/pmu` (na raiz do clone do
toolkit) e `pmu port package` de novo.

## 3. Patch de IL em `codepatch/Program.cs` (Mono.Cecil)

Roda sobre a `Assembly-CSharp.dll` **do aparelho** (a que está dentro do APK). Cada item imprime
`ok`/conta o que achou e aborta se nada foi encontrado (para não gerar build meio-patchada). Ele
detecta se a DLL é da build Windows (`WinSteamPlatform`/`WinGenericPlatform`) ou da build Linux
(`LinuxSteamPlatform`/`LinuxGenericPlatform`) e usa a plataforma e o caminho certos.

| # | Onde | O que muda | Por quê |
|--|--|--|--|
| 1 | `PlatformEnvironment..cctor` | `<Win\|Linux>SteamPlatform.Create()` → `<Win\|Linux>GenericPlatform.Create()` | a build Steam encerra (`SteamAPI.Init` falha → `Application.Quit`) sem Steam; a plataforma genérica de PC não usa Steam (save em `SaveGame.dat`) |
| 2 | `PCGamePlatform.GetInternalAOCPath/GetExternalAOCPath` | `ldstr "/PC/"` → `"/Steam/Win64/"` na build Windows, `"/Steam/"` na build Linux | a build Steam guarda `StreamingAssets/Steam/Win64` (Windows) ou `StreamingAssets/Steam` (Linux); sem isso, NullReference e "Now Loading" eterno |
| 3 | `PCMasterInput` getter `StartPress` | `(KeyCode)13` → `9` (Tab) | Start do pad → Tab; evita o Enter (ver item 5) |
| 4 | `KeyboardInput.ResetKeyBindings` (jogador 0) | UP/DOWN/LEFT/RIGHT = setas; PUNCH = `(KeyCode)10`; KICK = Escape(27); JUMP = `O`; SUPER = `P`; SPECIAL = `L`; START = Tab(9) | o pad entra como "teclado do jogador 1" via `UA_KEYMAP` |
| 5 | `KeyboardInput` getters de GUI e `PCMasterInput` getters de GUI | `GUIAction*` = `(KeyCode)10`; `GUIBack*` = Escape(27); `Start*` = Tab(9) | **Unity 2017.4 no Android entrega o Enter do teclado como `(KeyCode)10`, não `KeyCode.Return`** (issue conhecida do Unity); Escape vem da tecla *Back* do Android |
| 6 | `PCGamePlatform.BestLocalizationLanguage` | retorna `Language.Portuguese` (5) | padrão PT-BR (o save novo já nasce em português) |

Observações:

- O `GUIActionPress` de menus passa por `PCMasterInput.GUIActionPress(ref)` → `CheckKeyPress(10)` →
  `KeyboardInput.GetButtonPressed(GUIACTION)` → getter `KeyboardInput.GUIActionPress`; por isso os
  dois lados (getters do `PCMasterInput` e do `KeyboardInput`) olham para as mesmas teclas.
- Save antigo guarda o idioma em `Preferences.LanguageID`; para o padrão PT-BR valer num save já
  existente é preciso apagar `SaveGame.dat` (ou trocar o idioma em Options).

## 4. `UA_KEYMAP` (port.env)

O pad não é usado como gamepad (a build de PC só tem controles de teclado para o jogador 1);
`UA_KEYMAP` transforma os botões do pad em teclas do *teclado virtual* do `ua_host`:

```
up:up,down:down,left:left,right:right,lup:up,ldown:down,lleft:left,lright:right,
a:enter,b:back,x:o,y:l,l1:p,start:tab,select:back
```

- sem `UA_POINTER` (nada de cursor de mouse);
- `b:back` / `select:back`: no Android a tecla *Back* é lida pelo Unity como `KeyCode.Escape`
  (`escape` = KEYCODE_ESCAPE não é mapeada pelo player do Unity 2017.4; o chute não funcionava);
- `a:enter` (KEYCODE_ENTER) → Unity entrega `(KeyCode)10` (ver item 5 do patch).

## 5. Stubs ARM64 (`stubs/`)

`XInputInterface` e `DS4InputBridge` (P/Invoke de `XInputDotNetPure` / `DS4InputManaged`) não têm
biblioteca ARM no jogo: o `WinGenericPlatform.Awake` lança `DllNotFoundException` antes de montar
a lista de controles. Stubs mínimos (clang, `--target=aarch64-linux-gnu -nostdlib`):

- `libXInputInterface.so`: `XInputGamePadGetState` → `1167` (desconectado), `SetState` no-op;
- `libDS4InputBridge.so`: `DS4Input_ReadState` → `1` (desconectado), vibração/lightbar no-op,
  `DS4Input_GetLastResult` → `1`.

Vão em `ports/99vidas-pc/lib/` com `plugins.map`:

```
map XInputInterface lib libXInputInterface.so
map DS4InputBridge lib libDS4InputBridge.so
```

## 6. Como o build foi montado

O `patchscript` do setup rodou no PC (x86_64), fora do handheld, para evitar ida e volta do cartão:

- `setup/pmu` = build nativo do `setup-rs`; `setup/pmhlslcc` = build nativo;
- `setup/asmpatch` = wrapper para `tools/asmpatch/out/any/asmpatch` (o binário aarch64 do pacote
  não roda direto: `qemu-aarch64-static: Could not open /lib/ld-linux-aarch64.so.1`);
- `GAMEDIR=… DEVICE_ARCH=aarch64 controlfolder=<dir com 7zzs.aarch64> PORT_TITLE=99VidasGame
  PORT_NAME=99vidas-pc PMU_TPK=… bash setup/patchscript`.

Depois (v0.2, à mão): o `Assembly-CSharp.dll` dentro de `99VidasGame.apk` foi substituído pela
versão do `codepatch` (zip reescrito com entradas STORED, como o original), os stubs e o
`plugins.map` foram para `lib/`, e o `port.env` recebeu o `UA_KEYMAP`. Desde a v0.3 o setup aplica
o `codepatch` sozinho no empacotamento (seção 8).

## 7. Build Linux da Steam (depot 557043)

A build Linux (`99VidasGame.x86_64` + `99VidasGame_Data/`, Unity 2017.4.8f1, Mono) tem os mesmos
dados em outra árvore e é aceita pelo port. Diferenças tratadas:

- **Plataforma**: a DLL traz `LinuxSteamPlatform` (deriva de `SteamPlayPlatform`) e
  `LinuxGenericPlatform` (deriva de `PCGamePlatform`), no lugar de `WinSteamPlatform` e
  `WinGenericPlatform`. O `codepatch` detecta qual par existe na DLL.
- **Bundles**: ficam em `StreamingAssets/Steam/` direto (build Linux), sem o `Win64/` da build
  Windows. O patch 2 troca `"/PC/"` por `"/Steam/"` nesse caso.
- **Shaders**: a build Linux traz shaders OpenGL Core (GLCore41/43), não Direct3D 11. O
  `convert.json` pede `shaders.from = ["d3d11", "glcore"]`; cada build tem só os seus.

Medições no PC (x86_64, `pmu` nativo do `setup-rs`):

| build | `pmu convert` (`d3d11` + `glcore`) | `codepatch` na `Assembly-CSharp.dll` |
|--|--|--|
| Windows | 338/341 shaders, 935 programas, 3 avisos; 23,5 s | Windows: 1 cctor, 2 AOC, 1 StartPress, 3 GUIAction, 10 teclas, 7 getters, 1 idioma |
| Linux | 341 shaders, 2452 programas, 0 intraduzível, 2 GLCore41/43 extras; 17,5 s | Linux: mesmos números (1, 2, 1, 3, 10, 7, 1), caminho `/Steam/` |

Nota sobre maiúsculas (só para quem joga no PC Linux): o jogo pede `StreamingAssets/Steam/Scenes/`
com maiúscula, mas a pasta vem `scenes/`; num sistema de arquivos que diferencia maiúsculas (ext4)
dá tela preta na abertura, com `Scene 'Splashes' couldn't be loaded` no log. Criar um link
`Scenes -> scenes` na pasta resolve. No cartão do R36S (exFAT/FAT32) isso não ocorre.

## 8. Release v0.3: codepatch embutido no setup

Até a v0.2 o `Assembly-CSharp.dll` do APK era trocado à mão depois do setup. Na v0.3 o próprio
setup faz:

- `port.toml`: `files.assembly_patches = [{ name = "Assembly-CSharp.dll", command = "{setup}/files/codepatch {managed}/Assembly-CSharp.dll {out}/Assembly-CSharp.dll {managed}", files = [] }]`.
  O `pmu android-data` roda o comando antes de empacotar (o `patchscript` passa `--game-managed` e
  `--assembly-patch`; o `codepatch` imprime `build: Windows|Linux (...)`, os itens e `written`).
- `[build]` do `port.toml` roda `bash codepatch/build.sh` (NET 8, self-contained single file
  linux-arm64, 13,3 MB) e o `[build.outputs]` põe o binário em `setup/files/codepatch` do zip.
- `codepatch.csproj` passou para `net8.0` + `RollForward=Major` (igual ao `asmpatch`), sem trim
  problemático.

Verificado: o `setup/files/codepatch` do zip roda em aarch64 (container `--platform linux/arm64`)
e gera `Assembly-CSharp.dll` patcheada idêntica à do `codepatch` x86_64 (mesmo md5), nas builds
Windows e Linux.
