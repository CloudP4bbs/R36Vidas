# R36Vidas — 99Vidas no R36S (PortMaster)

Port **não oficial** do jogo **99Vidas** (QUByte Interactive, 2016) para o handheld **R36S**
(Linux aarch64 com GLES 3 + PortMaster), feito com o
[portmaster-unity](https://github.com/wild1walker/portmaster-unity): o jogo roda na **build de PC**
(Unity 2017.4.8f1, Mono) dentro do player Android 64-bit do Unity, executado nativamente pelo
`ua_host` — sem emulador, sem Android e sem tradução x86.

> ## Requisitos — leia antes de tudo
>
> - **Você precisa ter o 99Vidas na sua conta Steam** (App ID `557040`) e baixar a **build
>   Windows** num PC. O port **não inclui nenhum arquivo do jogo**: o próprio aparelho converte a
>   **sua cópia** na primeira execução.
> - **Este repositório não contém — e não pode receber — arquivos do jogo** (dados, executáveis,
>   músicas, sprites/arte do jogo) nem arquivos do Unity. Contribuições com esse tipo de conteúdo
>   serão removidas.
> - **99Vidas é © QUByte Interactive.** Este é um projeto de fã, sem nenhuma afiliação com a QUByte
>   Interactive ou com a Unity Technologies. Use somente com uma cópia legalmente obtida.
> - R36S (ou handheld aarch64 com GLES 3) com **PortMaster** instalado; uns **2 GB livres** no
>   cartão durante a instalação.

## Como instalar

1. No PC, com o Steam, instale o **99Vidas** (build Windows). Copie a pasta do jogo
   (a que tem `99VidasGame.exe`, `UnityPlayer.dll`, `steam_api64.dll` e a pasta
   `99VidasGame_Data/`) — ou um arquivo `.zip`/`.7z`/`.tar.gz` dela — para dentro de
   `ports/99vidas-pc/gamedata/` no cartão do R36S.
2. Copie o pacote do port (**Releases**) para o cartão: o `99VidasGame.sh` vai para `ports/` e a
   pasta `99vidas-pc/` para `ports/99vidas-pc/`. (Enquanto a release empacotada não está publicada,
   monte o pacote a partir do código — `docs/technical.md`, seção 6.)
3. No R36S, abra **99VidasGame** no menu Ports. O instalador do PortMaster mostra o progresso: ele
   confere a sua cópia, converte o jogo para o aparelho e empacota (alguns minutos). Se interromper,
   abra de novo: continua de onde parou. O log fica em `ports/99vidas-pc/patchlog.txt`.
4. Quando terminar, o jogo abre. O setup consome a pasta do jogo em `gamedata/` (os arquivos vão
   para o jogo convertido). O save fica em `ports/99vidas-pc/`.

> O cartão pode ser atualizado pelo mesmo caminho depois (basta substituir `ports/99vidas-pc/`).

## Controles

| Botão | Menus | No jogo |
|--|--|--|
| D-pad / analógico esquerdo | Navegar | Andar (setas) |
| **A** | Confirmar | Soco |
| **B** | Voltar | Chute |
| **X** | — | Pulo |
| **Y** | — | Especial |
| **L1** | — | Super |
| **Start** | Iniciar / Confirmar | Pausa |
| **Select** | Voltar | — |
| Select + Start | Sair (hotkey do PortMaster) | |

O padrão já sai em **PT-BR** (o jogo tem localização nativa; dá para trocar em Options).

## O que foi ajustado (resumo)

- **Shaders**: bug no conversor do toolkit para o layout de 2017.4 escondia ~140 variantes
  (Sprites/Default, partículas/fumaça, Amplify Color, Standard…) e o jogo ficava sem inimigos e sem
  fumaça. Corrigido em `converter/bindings-2017-dim-sampler.patch`.
- **Sem Steam no aparelho**: a build de PC encerra se o Steam não responde; o patch de IL troca a
  plataforma `WinSteamPlatform` por `WinGenericPlatform` (save local do PC).
- **Caminho dos dados**: o jogo procurava os bundles em `StreamingAssets/PC/`; a build do Steam os
  guarda em `StreamingAssets/Steam/Win64/`. Patch de IL.
- **Controles nativos (sem cursor)**: o pad vira o *teclado* do jogador 1 (`UA_KEYMAP`), com as
  teclas e os getters de GUI ajustados por IL (o Enter do teclado Android no Unity 2017.4 chega
  como `(KeyCode)10`, não `KeyCode.Return`; o Escape vem da tecla *Back*). Stubs ARM64 para
  `XInputInterface`/`DS4InputBridge` (o jogo não acha Xbox/DS4 e segue).
- **Padrão PT-BR**: `BestLocalizationLanguage` fixado em `Portuguese` (o save novo nasce em PT-BR).

Detalhes técnicos e como o pacote foi construído: [`docs/technical.md`](docs/technical.md).

## Estrutura do repositório

```
codepatch/      patcher de IL (Mono.Cecil) usado na Assembly-CSharp.dll do jogo
stubs/          fontes C dos stubs ARM64 (XInputInterface, DS4InputBridge)
converter/      patch do conversor (setup-rs/crates/shaderx/src/bindings.rs)
pm/             arquivos do port (99VidasGame.sh, port.toml, port.env, README do port…)
docs/           notas técnicas
```

## Histórico

- **v0.2** — rota **build de PC** (Unity 2017.4.8f1, Mono, `mono-arm64`): shaders completos,
  controles nativos (sem cursor), PT-BR padrão. É a versão deste repositório.
- v0.0.1 — rota Android (APK arm64 IL2CPP 2021.3.11f1) — abandonada (menos fiel; controles
  dependiam de cursor/toque). Notas guardadas em `docs/historico-rota-android/`.

## Créditos e licenças

- **99Vidas** © QUByte Interactive. Todos os direitos do jogo são dos seus autores; nada do jogo
  está (ou pode estar) aqui.
- **portmaster-unity** (wild1walker) — MIT: `ua_host`, conversor e ferramentas (`pmu`).
- **Mono.Cecil** (MIT), **.NET** (MIT), **SDL2** (zlib), **Mono** (licenças próprias), Unity ©
  Unity Technologies.
- O código e a documentação deste repositório são **MIT** (`LICENSE`).
