# Overlay Now Playing (Hyprland + Quickshell)

Overlay em tela cheia para o Hyprland com capa circular em destaque, fundo
em gradiente tonal derivado da capa, controles MPRIS, cor de destaque extraída
da capa e visualizador CAVA em anel ao redor da capa.

## Requisitos

- Quickshell 0.3.2+ (testado com Quickshell 0.3.2)
- Qt 6.7+ (a capa usa `ClippingRectangle`; testado com Qt 6.12)
- Hyprland 0.56+ (testado com 0.56.2)
- `cava`, `imagemagick`, `jq`, `curl`
- Opcional: `playerctl` para depuração de MPRIS
- Acesso à internet para buscar letras na LRCLIB
- Player MPRIS ativo (Mixtapes, Dorion, YouTube Music, navegador com extensão etc.)
- PipeWire/PulseAudio com um sink monitor disponível para o CAVA

No Arch Linux:

```bash
sudo pacman -S --needed quickshell cava imagemagick jq curl playerctl
```

## Executar

A config fica em `~/.config/quickshell/overlay/` e o entry point é `shell.qml`:

```bash
quickshell -c overlay
```

O `exec-once` e o atalho já estão em
`~/.config/hypr/modules/quickshell-overlay.conf`:

```ini
exec-once = quickshell -c overlay
bind = SUPER, M, exec, quickshell -c overlay ipc call overlay toggle
```

O antigo atalho de desligar foi movido para `SUPER+SHIFT+M` em
`~/.config/hypr/modules/keybindings.conf`.

## IPC

```bash
quickshell -c overlay ipc call overlay toggle
quickshell -c overlay ipc call overlay hide
quickshell -c overlay ipc call overlay status   # estado em JSON
quickshell -c overlay ipc call overlay playpause
quickshell -c overlay ipc call overlay next
quickshell -c overlay ipc call overlay previous
quickshell -c overlay ipc call overlay shuffle
quickshell -c overlay ipc call overlay queue    # abre/fecha o popup
```

**Atenção:** `ipc call overlay show` é interceptado pelo subcomando `show` da
própria CLI do Quickshell e imprime a ajuda. Use `--` para chamar a função:

```bash
quickshell -c overlay ipc call overlay -- show
```

`hide` e `toggle` funcionam sem `--`.

## Funcionamento

- **Fundo:** gradiente vertical tonal derivado da cor principal da capa. O topo
  usa a cor clareada e a base vai para branco ou preto conforme a luminância da
  capa; texto, ícones e botões adaptam o contraste.
- **Capa central:** `ClippingRectangle` do Quickshell em formato circular e
  sombra via `MultiEffect`. A arte acompanha o MPRIS em tempo real e o CAVA
  desenha as barras em volta dela.
- **Letra sincronizada:** `LyricsService.qml` consulta
  `https://lrclib.net/api/get?artist_name=...&track_name=...`, usa
  `syncedLyrics` e exibe a frase correspondente à posição atual do MPRIS,
  abaixo da capa. Sem resultado, faixa instrumental, erro de rede ou JSON
  inválido, a linha fica vazia (sem mensagem de erro na interface).
- **Controles:** ordem aleatória, anterior, play/pause, próximo e fila. O ícone
  de play alterna entre ▶ e ⏸ conforme `playbackState`. O botão central usa a
  cor dominante da capa, extraída com ImageMagick e cacheada por URL.
- **CAVA:** processo iniciado somente enquanto o overlay está visível, lendo
  `~/.config/cava/quickshell.ini` e consumindo o stdout com `SplitParser`. As
  64 barras são desenhadas radialmente ao redor da capa, crescendo para fora.
  Ao esconder o overlay o processo recebe SIGTERM e nenhum `cava` fica órfão.
- **Foco:** `WlrLayershell.keyboardFocus: OnDemand`. O overlay não toma o foco
  do jogo/app ao abrir; `Esc` fecha (ou fecha o popup de fila primeiro) e o
  botão ✕ também fecha.
- **Monitor:** ao abrir, o overlay escolhe o monitor focado no Hyprland.

## Ordem aleatória

O botão usa a propriedade `Shuffle` da interface MPRIS
`org.mpris.MediaPlayer2.Player`, que o Mixtapes implementa como leitura e
escrita. O Quickshell expõe isso como `MprisPlayer.shuffle`; o overlay apenas
alterna a propriedade e reflete o estado real do player.

A interface não usa atalhos de teclado nem `sendshortcut`, então funciona sem
roubar o foco da janela do Mixtapes. Em players que não publiquem `Shuffle`, o
botão fica desabilitado.


## Fila

O `MprisPlayer` do Quickshell 0.3.x não expõe a fila de reprodução, e a
especificação MPRIS também não padroniza uma. O botão ☰ abre um card com
"Fila indisponível" e uma explicação; a leitura de uma eventual propriedade
`queue` já está preparada para versões/players que a publiquem.

## Estrutura

```text
overlay/
├── shell.qml                 # ShellRoot + IpcHandler + LazyLoader
├── Overlay.qml               # PanelWindow, layout, fundo, toasts
├── components/
│   ├── CavaRing.qml          # Process do CAVA + barras radiais
│   ├── ControlBar.qml        # controles e extração de cor
│   ├── ControlButton.qml
│   ├── CoverArt.qml          # capa circular/arredondada + sombra
│   ├── ShuffleIcon.qml       # ícone monocromático de ordem aleatória
│   └── QueuePopup.qml
├── services/
│   ├── MprisBridge.qml       # seleção reativa do player MPRIS
│   ├── ColorExtractor.qml    # magick, cache, gradiente tonal e contraste
│   └── LyricsService.qml     # LRCLIB + letras sincronizadas
└── assets/placeholder.png
```

Config do CAVA: `~/.config/cava/quickshell.ini` (64 barras, 60 fps, saída raw
em `/dev/stdout`).

## Solução de problemas

- **`Not ready to accept queries yet`:** o Quickshell ainda está carregando ou
  recarregou a config; aguarde `Configuration Loaded` e tente de novo.
- **Nenhum player / MPRIS vazio:** confira `playerctl -l` e
  `playerctl metadata`. Vários players são pontuados; um player tocando e com
  "youtube"/"mixtapes"/"ytm" no nome tem prioridade.
- **Sem cor na capa:** verifique `magick` e se a URL da arte é acessível. URLs
  `file://`, `http://` e `https://` são aceitas; o resultado fica em cache.
- **CAVA sem barras:** teste a config manualmente:

  ```bash
  cava -p ~/.config/cava/quickshell.ini
  ```

  Se as barras ficarem em zero, ajuste `[input] source` para o monitor correto
  do PipeWire.
- **Atalho não abre:** confira `hyprctl configerrors` e
  `hyprctl binds | grep -i quickshell`.

## Limitações conhecidas

- Ordem aleatória depende de o player publicar a propriedade MPRIS `Shuffle`.
  Testado e suportado no Mixtapes; em players sem essa propriedade o botão
  fica desabilitado.
- A fila não está disponível via MPRIS/Quickshell 0.3.x.
- A letra depende da LRCLIB ter a faixa com `syncedLyrics`. Se não houver
  correspondência exata ou a rede falhar, o overlay não exibe letra.
- O fundo é propositalmente opaco para não vazar o desktop; o blur de camada do
  Hyprland não é necessário (e não teria efeito sobre uma superfície opaca).
- Capas remotas dependem do delegate HTTP do ImageMagick e do carregamento de
  rede do Qt; em caso de falha, a capa placeholder é usada.
