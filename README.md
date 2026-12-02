# R36Vidas 0.0.1

Port do **99Vidas** (build Android arm64 oficial, Unity 2021.3.11f1 / IL2CPP) para handhelds
ARM64 com **PortMaster** — feito e testado no **R36S** (RK3326, Mali-G31 MP2, 1 GB, 640x480,
ArkOS/dArkOS).

Não é recomp: o jogo roda nativo a partir da própria APK Android, através do runtime
`ua_host` do toolkit **PortMaster-Unity** (Android/JNI emulado sobre libhybris).

## Aviso legal (leia antes de usar)

**Este repositório não contém nenhum arquivo do jogo.** Não há APK, OBB, textura, som, fonte,
nem qualquer trecho de código do 99Vidas aqui dentro — só o "casco" do port (launcher, configuração,
metadados, scripts de setup) e o zip do PortMaster que monta esse casco.

Para jogar, **você precisa fornecer seus próprios arquivos do jogo**, obtidos legalmente.
Sem esses arquivos o port não passa da tela de erro do instalador.

99Vidas, seu nome, arte, áudio e código são propriedade da **QUByte Interactive**. Este port não é
afiliado, patrocinado nem endossado pela QUByte. Uso pessoal; não redistribua os arquivos do jogo.

## Requisitos

- Handheld ARM64 (aarch64) com PortMaster instalado (testado em R36S / ArkOS).
- **99Vidas v1.0.6** (Unity 2021.3.11f1) na forma de:
  - `.xapk`, ou
  - `.apk` + os `.obb` que vierem junto.
- ~400 MB livres no cartão (o setup instala 275 MB além dos arquivos de origem).

## Instalação

1. Copie `99vidas.zip` (pasta `out/`) para `roms/ports/` no cartão (não descompacte).
2. Abra **Ports** no frontend e rode `99Vidas`: ele cria `roms/ports/99vidas/gamedata/`.
3. Copie **seus** arquivos do jogo para `roms/ports/99vidas/gamedata/`
   (`*.xapk`, `*.apk`, `*.obb`).
4. Rode de novo. O primeiro launch faz o setup (instala a APK, aplica o patch do player e o
   relayout) — leva poucos minutos e não baixa nada da internet.

A pasta `gamedata/` é sua: nada dela é versionado aqui.

## Controles

O jogo lê o gamepad direto (sem gptokeyb2 mapeando teclas; o gptokeyb2 só cuida do atalho de sair).

| Botão | Ação |
|---|---|
| D-pad / analógico esquerdo | mover, navegar no menu |
| **START** | confirmar nos menus (`A` não confirma nas telas de menu do jogo) |
| A / B / X / Y | ações do jogo |
| Analógico direito | cursor (modo ponteiro) |
| **R2** | clique com o cursor (é o que confirma a escolha de personagem, que só aceita toque no original) |
| START + SELECT (3 s) | sair pelo PortMaster |

O esquema de ponteiro vem de `99vidas/port.env`: `UA_POINTER=touch`, `UA_POINTER_MOVE=rstick`,
`UA_POINTER_BUTTONS=r2:left`, `UA_POINTER_TOGGLE=r3`. Dá para editar no cartão, sem recompilar.

## Status desta versão (0.0.1)

Verificado no rig emulado (aarch64 + GL por software), ainda não no hardware final:

- instala (10 s, 275 MB) e abre sem travar;
- passa da tela `LOADING ...` → título → menu → `LOCAL` / `CAMPAIGN` / `NEW GAME` / dificuldade →
  escolha de personagem → fase com diálogo ("HEY BUDDY, IS THERE A REPAIR SHOP?");
- áudio presente; saves e preferências gravam na pasta do port;
- cabe em 1 GB: RSS ~490–655 MB; reensaio com teto de 950 MB (cgroup, 2 núcleos) sem OOM;
- pendente: desempenho real no RK3326/Mali-G31 (o rig não mede fps), validação do clique por
  R2 na escolha de personagem no console e as capturas oficiais (`screenshot.png` / `cover.png`).

Relatório técnico completo: `docs-progress.md`.

## Estrutura

```
out/99vidas.zip        release PortMaster (só casco + runtime; nenhum arquivo do jogo)
99vidas/               conteúdo instalado no cartão: port.env, port.json, gameinfo.xml, ini, setup
99Vidas.sh             launcher (PortMaster)
port.toml              fonte de configuração do port (metadados, runtime, lowmem)
port.build.json        snapshot usado pelo empacotador (pmu)
package.sh             como reempacotar
docs-progress.md       histórico de desenvolvimento, medições e armadilhas
```

## Reempacotar

```bash
pmu port package . --out out
```

Requer o toolkit PortMaster-Unity. O empacotador lê `port.build.json`; editar só o `port.toml`
não muda o release sem rodar `pmu port new --config port.toml --force` antes.

## Créditos

- Port e runtime: **PortMaster-Unity** (`ua_host`, `pmu`).
- Jogo: **QUByte Interactive** — 99Vidas (2016), tributo aos beat 'em ups dos anos 80/90.

Versão **0.0.1** · repositório privado · uso pessoal.
