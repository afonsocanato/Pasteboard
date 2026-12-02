<p align="center">
  <img src="docs/logo.png" width="128" alt="Pasteboard">
</p>

<h1 align="center">Pasteboard</h1>

<p align="center">
  Gestor de área de transferência (clipboard) nativo para macOS.<br>
  Vive na barra de menus, abre com um atalho e esquece tudo quando o fechas.
</p>

---

## O que faz

- Guarda **tudo o que copias** (texto e imagens) enquanto a app está aberta.
- Abre com um **atalho global** (`⌃V` por defeito) numa janela pequena, junto ao Dock.
- **Pesquisa** instantânea no histórico.
- Cola o item escolhido **diretamente** na app onde estavas.
- **Limpar histórico** com um único clique.
- **Privado por desenho:** o histórico fica só em memória, ignora gestores de passwords e não envia nada para lado nenhum.

## Painel

<p align="center">
  <img src="docs/painel.png" alt="Painel do histórico do Pasteboard">
</p>

O painel é pequeno (290×320), **abre ao centro, em baixo, logo acima do Dock**, e podes **arrastá-lo** pelo fundo para onde preferires.
Cada linha mostra o conteúdo, a app de origem e há quanto tempo foi copiado. O ícone do lixo limpa o histórico, e o número no canto inferior direito é o total de itens.

## Atalhos de teclado

| Tecla | Ação |
|---|---|
| `⌃V` | Abrir / fechar o painel (configurável) |
| `↑` `↓` | Navegar na lista |
| `⌘⌫` | Apagar o item selecionado |
| `esc` | Fechar o painel |
| *(escrever)* | Pesquisar |

Clicar num item também o cola.

## Menu da barra

Clica no ícone da prancheta na barra de menus:

```
Abrir histórico  (⌃V)
─────────────────────────
Limpar histórico
Atalho: ⌃V              ▸   ✓ ⌃V
                                ⌃⌘V
                                ⇧⌘V
                                ⌥⌘V
                                ⌃⌥V
                                ⌃⇧V
                                ─────────
                                Personalizar…
─────────────────────────
Pausar captura
Abrir automaticamente quando o Mac arranca
─────────────────────────
Sair do Pasteboard
```

### Mudar o atalho

Em **Atalho** escolhes uma das combinações prontas ou **Personalizar…** e carregas na combinação que quiseres.
Tem de incluir pelo menos `⌃`, `⌥` ou `⌘`.

> `⌃V` já tem uso próprio em alguns programas (por exemplo no Terminal e no vim). Enquanto o Pasteboard estiver aberto, o atalho global tem prioridade; se te atrapalhar, muda-o aqui.

## Limpar o histórico

- **Menu da barra → Limpar histórico** ou o **ícone do lixo** no painel.
- Apaga **tudo**, incluindo os itens fixados, sem pedir confirmação.
- Não há limite de itens nem apagamento por tempo: o histórico só cresce até o limpares, **fechares a app ou desligares o Mac**.
- Só limpa o histórico. O que estiver nesse momento na área de transferência mantém-se.

## Privacidade

- **Só em memória.** Não existe ficheiro de histórico. As imagens copiadas ficam temporariamente em `~/Library/Application Support/Pasteboard/images`, e essa pasta é esvaziada ao abrir e ao fechar a app.
- **Ignora conteúdo sensível:** tudo o que as apps marcam como confidencial ou temporário (convenção `org.nspasteboard.*`) e as cópias feitas a partir de 1Password, Bitwarden, KeePassXC, LastPass, Dashlane, Passwords e Acesso a Porta-chaves.
- **Pausar captura** no menu para deixares de registar temporariamente.
- Sem rede, sem analytics, sem contas.

## Instalação

Requer **macOS 14 (Sonoma) ou mais recente** e as Command Line Tools / Xcode (Swift 5.9+).

```bash
./build.sh                  # compila e cria build/Pasteboard.app
open build/Pasteboard.app   # abre a app
```

Para a manteres instalada:

```bash
cp -R build/Pasteboard.app /Applications/
```

Depois ativa **Abrir automaticamente quando o Mac arranca** no menu da barra.

Como a app é compilada localmente, na primeira abertura o macOS pode pedir confirmação (clique direito → Abrir). O `build.sh` assina com o teu certificado "Apple Development" se existir (senão usa assinatura *ad-hoc*).

### Permissão de Acessibilidade (colar automático)

Para colar diretamente na app onde estavas, o Pasteboard simula `⌘V`, o que exige a permissão de **Acessibilidade**.
É pedida uma vez, em **Definições do Sistema → Privacidade e Segurança → Acessibilidade**.

Sem a permissão tudo funciona na mesma, só que o item escolhido fica na área de transferência e tens de fazer tu `⌘V`.
O atalho global **não** precisa de nenhuma permissão.

> Com assinatura ad-hoc (sem certificado), o macOS pode voltar a pedir a permissão de Acessibilidade sempre que recompilares. Com o certificado "Apple Development" a permissão mantém-se.

## Estrutura do projeto

```
Pasteboard/
├── Package.swift
├── build.sh                      # compila e monta o .app (ícone, Info.plist, assinatura)
├── Resources/AppIcon.icns        # ícone da app
├── Tools/make-icon.swift         # gera o ícone por código: swift Tools/make-icon.swift .
├── docs/                         # imagens deste README
└── Sources/Pasteboard/
    ├── main.swift                # arranque (app só de barra de menus, sem Dock)
    ├── AppDelegate.swift         # menu da barra, painel flutuante, teclas
    ├── PanelView.swift           # interface do painel (SwiftUI)
    ├── ClipStore.swift           # histórico em memória e imagens temporárias
    ├── PasteboardMonitor.swift   # deteta cópias, filtros de privacidade, colar
    ├── HotKey.swift              # atalho global (Carbon)
    ├── Prefs.swift               # preferências (atalho, pausa)
    └── Icon.swift                # ícone da barra de menus
```

## Resolução de problemas

| Problema | O que fazer |
|---|---|
| O atalho não abre nada | Pode estar a ser usado por outra app. Escolhe outro em **Atalho**. |
| Escolho um item mas não cola | Dá a permissão de Acessibilidade (ver acima) ou faz `⌘V` manualmente. |
| Não aparece o ícone na barra | A app pode estar fechada: `open build/Pasteboard.app`. |
| Uma cópia não aparece | Pode vir de um gestor de passwords (ignorado de propósito) ou a captura está em pausa. |

## Desenvolvimento

```bash
./build.sh
build/Pasteboard.app/Contents/MacOS/Pasteboard --show   # abre o painel logo no arranque (útil para capturas)
```

Os tamanhos do painel estão em `PanelView.swift` (`.frame`) e `AppDelegate.swift` (`FloatingPanel`), e têm de coincidir.
O ícone da app regenera-se com `swift Tools/make-icon.swift .`.
