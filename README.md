<p align="center"><img src="scripts/paws_found_ui/icon_dark.png" width="112" alt="Paws & Found icon"></p>

# Paws & Found
---
☕ **[BUY ME A COFFEE](https://buymeacoffee.com/marcelohcoe)**

You can buy me a coffee to support and keep developing GTA VI Story Mode. Remember, the mod is free and will always remain free!
---
**English** | [Português](#português)

Paws & Found adds a lost pet app to your in-game phone in GTA VI. Pick a request, meet the owner, search the area and bring their dog, cat or chicken back home for a reward.

**[Download the latest version](../../releases/latest)**

| Requests | Rescue | Reviews | Profile |
|:---:|:---:|:---:|:---:|
| ![Requests](images/requests.png) | ![Rescue](images/rescue.png) | ![Reviews](images/reviews.png) | ![Profile](images/profile.png) |

| Find the pet | Take it home | Get your thanks |
|:---:|:---:|:---:|
| ![Find the pet](images/call.png) | ![Take it home](images/following.png) | ![Get your thanks](images/thanks.png) |

**Contents:** [Features](#features) · [Requirements](#requirements) · [Install](#install) · [Open the app](#open-the-app) · [Controls](#controls) · [How a rescue works](#how-a-rescue-works) · [Reviews and levels](#reviews-and-levels) · [Languages](#languages) · [Troubleshooting](#troubleshooting) · [Roadmap](#roadmap) · [Credits](#credits)

## Features

- A real app on the in-game phone, drawn on the phone's own screen, with three tabs: **Requests**, **Reviews** and **Profile**.
- Dogs, cats and chickens, each with its own behavior and reward.
- Owners who rate you from 1 to 5 stars and leave a message, with their picture and the pet's.
- Levels that raise the reward.
- Pets that follow you on foot, run along with your motorcycle, bicycle or scooter, and ride inside other vehicles.
- 13 languages, following the language of your game.
- Made for story mode and kept out of its way: a rescue is cancelled if a mission starts.

## Requirements

- **GTA VI**, build 1.0.2.1. The mod was made and tested on **Vodka Continued**.
- **[VISE](https://github.com/letilav0/VISE)**, with the `vise-luau.asi` plugin in the `plugins` folder.
- This line in `vise.ini`, or scripts won't load:

  ```ini
  enable_luau_watch = true
  ```

## Install

1. Back up your save.
2. Download the zip from the [latest release](../../releases/latest) and extract it.
3. Copy the `scripts` folder into your game launcher's folder, the one that holds `vise.ini`.
4. If Windows asks to replace `world_nav.luau`, `npc_director.luau` or `prompt_helpers.luau`, keep the ones you already have. They are VISE libraries that other mods may use.
5. Start the game.

You should end up with this:

```text
your launcher folder
├─ vise.ini
├─ plugins
│  └─ vise-luau.asi
└─ scripts
   ├─ paws_and_found.luau
   ├─ lib
   └─ paws_found_ui
```

**Update:** copy the new `scripts` folder over the old one and replace the Paws & Found files. Your level and reviews are kept.

**Uninstall:** delete `scripts/paws_and_found.luau`, the `scripts/lib/paws_found_*.luau` files and the `scripts/paws_found_ui` folder.

## Open the app

1. Load your story mode save.
2. Take out the phone as you normally do.
3. Pick the **Paws & Found** icon on the home screen.

## Controls

| Action | Keyboard | Controller |
|---|---|---|
| Move through the list | Arrow keys | D-pad |
| Change tab | `Q` / `E`, or left / right | LB / RB (L1 / R1), or left / right |
| Select | `Enter` | A (Cross) |
| Back, close | `Backspace` | B (Circle) |
| Talk, call or return the pet | On-screen prompt, or `E` | On-screen prompt |

The analog stick does nothing in the app.

## How a rescue works

1. **Pick a request.** The **Requests** tab shows three lost pets, with the owner and the reward.
2. **Meet the owner.** Follow the marker on your map and talk to them.
3. **Search the area.** A circle appears on the map, and the text on screen tells you if you are getting closer.
4. **Call the pet.** Get close and use the prompt. Each kind reacts in its own way:

   | Pet | Base reward | What to expect |
   |---|---|---|
   | Dog | $200 | Comes when you call |
   | Cat | $300 | Runs away if you rush at it, so walk |
   | Hen or rooster | $350 | Bolts up to twice, so chase it |

5. **Take it home.** The pet follows you back to the owner. If it falls behind or gets stuck, it is brought back to you.
6. **Get paid.** The money goes to BuckMe if you have a balance there, and to your wallet if you don't.

To drop a rescue, open the app and choose **Give up**. **Show on the map** marks the way again.

## Reviews and levels

Every owner rates you from 1 to 5 stars. What counts is how long you took:

- from accepting the request to the first talk (up to 2 stars less);
- from that talk to bringing the pet back (up to 2.5 stars less).

The time you are allowed grows with the distance, and staying within it costs nothing. The **Reviews** tab keeps the last 30, and you can open each one to read the message and see your times.

You go up a level every 5 rescues, up to level 10. Each level adds $50 to every reward. The **Profile** tab shows your level, your average score, the pets you rescued and what you earned.

## Languages

| | | |
|---|---|---|
| English | Português (Brasil) | Español (España) |
| Español (Latinoamérica) | Français | Deutsch |
| Italiano | Polski | Русский |
| 日本語 | 한국어 | 简体中文 |
| 繁體中文 | | |

The mod follows the language of the game. To choose another one, open `scripts/paws_and_found.luau` and change `LANGUAGE = "auto"` near the top to one of these: `en`, `pt`, `es`, `es_mx`, `fr`, `de`, `it`, `pl`, `ru`, `ja`, `ko`, `zh_cn`, `zh_tw`.

![The app in German, Japanese, Russian, Korean and Simplified Chinese](images/languages.png)

The translations have not been checked by native speakers yet. Corrections are welcome: every text is in `scripts/lib/paws_found_text.luau`.

## Troubleshooting

- **The icon isn't on the phone.** Check that `vise-luau.asi` is in `plugins`, that `enable_luau_watch = true` is in `vise.ini` and that `scripts` is next to `vise.ini`. Then look for `Paws & Found` in `vise.log`: a line that ends with `ready (phone app)` means the mod loaded.
- **The app closes by itself with a message.** It couldn't use the phone's screen. Put the phone away, take it out and try again.
- **My map waypoint changed.** The mod uses the waypoint to guide you, so it replaces one you set yourself.
- **The rescue was cancelled.** That happens when a mission starts, or when the scripts are reloaded.
- **The owner doesn't look like the picture.** The pictures are illustrations, one per breed and per type of owner.

## Bugs and suggestions

Found a bug or have an idea? Open an [issue](../../issues). For a bug, say what you were doing, which version of VISE you use, and paste the `Paws & Found` lines from `vise.log`.

## Roadmap

- [ ] New animals unlocked by level, with bigger rewards
- [ ] NPCs with pets you already know
- [ ] Help the zoo find its lost animals
- [ ] Style upgrades, such as clothes and vehicles

## Credits

Mod by **CapraCoding**. It stands on the work of these projects:

- **[VISE](https://github.com/letilav0/VISE)** by letilav0 (MIT): the script extender that runs the mod. The app's drawing and input code are modified copies of its UI kit, and `world_nav`, `npc_director` and `prompt_helpers` are its libraries. The character models come from its catalogue, which credits Kerosene by ACDevkit (MIT).
- **[phone-kit](https://github.com/dazacode/phone-kit)** by dazacode (MIT): the way to put an app on the phone's own screen. Its notice credits vise-trailer and Palmshift for working out the method.
- **Leonida Mapa**: the places where owners and pets appear were taken from version 1.0.0. Its data comes from:
  - **[Open GTA 6 Map](https://github.com/fbritoferreira/gta6)** by fbritoferreira and contributors, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Changes: coordinates converted, places filtered, names removed and close ones merged.
  - **[GTAVIMap](https://jeanropke.github.io/GTAVIMap/)** by jeanropke, reused with the author's permission.
- **Roboto** by Google (Apache 2.0) and **[Noto Sans CJK](https://github.com/notofonts/noto-cjk)** by Adobe and Google (SIL OFL 1.1): the app's letters.

## License

Paws & Found is released under the [MIT License](LICENSE): use it, change it and share it, as long as you keep the credit.

That covers CapraCoding's own work. The parts made by others keep their own licences, found in [`licenses`](licenses): the VISE code and libraries (MIT), the fonts (Apache 2.0 and SIL OFL 1.1) and the map places in `scripts/lib/paws_found_places.luau` (CC BY 4.0 for the Open GTA 6 Map data, and jeanropke's permission for the GTAVIMap data).

This is an unofficial fan project. It is not affiliated with or endorsed by Rockstar Games or Take-Two Interactive, and it contains no game files.

---

# Português

[English](#paws--found) | **Português**

O Paws & Found coloca um app de animais perdidos no celular do jogo, no GTA VI. Escolha um pedido, encontre o dono, procure na área e leve o cachorro, gato ou galinha de volta para casa em troca de uma recompensa.

**[Baixar a versão mais recente](../../releases/latest)**

## O que tem no mod

- Um app de verdade na tela do celular do jogo, com três abas: **Pedidos**, **Histórico** e **Perfil**.
- Cachorros, gatos e galinhas, cada um com seu comportamento e sua recompensa.
- Donos que dão de 1 a 5 estrelas e deixam uma mensagem, com a imagem deles e do animal.
- Níveis que aumentam a recompensa.
- Animais que seguem você a pé, correm atrás da sua moto, bicicleta ou scooter e vão dentro dos outros veículos.
- 13 idiomas, seguindo o idioma do seu jogo.
- Feito para o modo história, sem atrapalhar: o resgate é cancelado se uma missão começar.

## Requisitos

- **GTA VI**, build 1.0.2.1. O mod foi feito e testado no **Vodka Continued**.
- **[VISE](https://github.com/letilav0/VISE)**, com o plugin `vise-luau.asi` na pasta `plugins`.
- Esta linha no `vise.ini`, senão os scripts não carregam:

  ```ini
  enable_luau_watch = true
  ```

## Instalação

1. Faça backup do seu save.
2. Baixe o zip da [versão mais recente](../../releases/latest) e extraia.
3. Copie a pasta `scripts` para a pasta do launcher do jogo, aquela onde está o `vise.ini`.
4. Se o Windows perguntar se quer substituir `world_nav.luau`, `npc_director.luau` ou `prompt_helpers.luau`, mantenha os que você já tem. São bibliotecas do VISE que outros mods podem usar.
5. Abra o jogo.

**Atualizar:** copie a pasta `scripts` nova por cima da antiga e substitua os arquivos do Paws & Found. Seu nível e suas avaliações continuam salvos.

**Remover:** apague `scripts/paws_and_found.luau`, os arquivos `scripts/lib/paws_found_*.luau` e a pasta `scripts/paws_found_ui`.

## Como abrir o app

1. Carregue seu save do modo história.
2. Pegue o celular como você já faz no jogo.
3. Escolha o ícone **Paws & Found** na tela inicial.

## Controles

| Ação | Teclado | Controle |
|---|---|---|
| Andar pela lista | Setas | Setinhas |
| Trocar de aba | `Q` / `E`, ou esquerda / direita | LB / RB (L1 / R1), ou esquerda / direita |
| Escolher | `Enter` | A (X no PlayStation) |
| Voltar, fechar | `Backspace` | B (Círculo) |
| Conversar, chamar ou devolver o animal | Botão na tela, ou `E` | Botão na tela |

O analógico não faz nada no app.

## Como funciona um resgate

1. **Escolha um pedido.** A aba **Pedidos** mostra três animais perdidos, com o dono e a recompensa.
2. **Encontre o dono.** Siga o marcador no mapa e converse.
3. **Procure na área.** Um círculo aparece no mapa, e o texto na tela avisa se você está chegando perto.
4. **Chame o animal.** Chegue perto e use o botão na tela. Cada um reage de um jeito:

   | Animal | Recompensa inicial | O que esperar |
   |---|---|---|
   | Cachorro | $200 | Vem quando você chama |
   | Gato | $300 | Foge se você chegar correndo, então vá andando |
   | Galinha ou galo | $350 | Dispara até duas vezes, então corra atrás |

5. **Leve para casa.** O animal segue você até o dono. Se ficar para trás ou preso, ele é trazido de volta para perto.
6. **Receba.** O dinheiro vai para a BuckMe se você tiver saldo lá, ou para a carteira se não tiver.

Para largar um resgate, abra o app e escolha **Desistir**. A opção **Marcar no mapa** mostra o caminho de novo.

## Avaliações e níveis

Cada dono dá uma nota de 1 a 5 estrelas. O que conta é o tempo que você levou:

- do aceite até a primeira conversa (tira até 2 estrelas);
- dessa conversa até a entrega do animal (tira até 2,5 estrelas).

O tempo permitido aumenta com a distância, e ficar dentro dele não tira nada. A aba **Histórico** guarda as 30 últimas avaliações, e você pode abrir cada uma para ler a mensagem e ver seus tempos.

Você sobe de nível a cada 5 resgates, até o nível 10. Cada nível soma $50 a todas as recompensas. A aba **Perfil** mostra seu nível, sua nota média, os animais resgatados e quanto você ganhou.

## Idiomas

| | | |
|---|---|---|
| English | Português (Brasil) | Español (España) |
| Español (Latinoamérica) | Français | Deutsch |
| Italiano | Polski | Русский |
| 日本語 | 한국어 | 简体中文 |
| 繁體中文 | | |

O mod segue o idioma do jogo. Para escolher outro, abra `scripts/paws_and_found.luau` e troque `LANGUAGE = "auto"`, perto do começo, por um destes: `en`, `pt`, `es`, `es_mx`, `fr`, `de`, `it`, `pl`, `ru`, `ja`, `ko`, `zh_cn`, `zh_tw`.

As traduções ainda não foram revisadas por falantes nativos. Correções são bem-vindas: todos os textos estão em `scripts/lib/paws_found_text.luau`.

## Problemas comuns

- **O ícone não aparece no celular.** Confira se o `vise-luau.asi` está em `plugins`, se `enable_luau_watch = true` está no `vise.ini` e se a pasta `scripts` está ao lado do `vise.ini`. Depois procure `Paws & Found` no `vise.log`: uma linha que termina com `ready (phone app)` mostra que o mod carregou.
- **O app fecha sozinho com um aviso.** Ele não conseguiu usar a tela do celular. Guarde o celular, pegue de novo e tente outra vez.
- **Meu marcador no mapa mudou.** O mod usa o marcador de destino para guiar você, então ele substitui o que você tiver colocado.
- **O resgate foi cancelado.** Isso acontece quando uma missão começa ou quando os scripts são recarregados.
- **O dono não é igual à imagem.** As imagens são ilustrações, uma por raça e uma por tipo de dono.

## Bugs e sugestões

Achou um bug ou tem uma ideia? Abra uma [issue](../../issues). Se for um bug, conte o que estava fazendo, diga a versão do seu VISE e cole as linhas com `Paws & Found` do `vise.log`.

## Próximos passos

- [ ] Novos animais por nível, com maior recompensa
- [ ] NPCs com animais já conhecidos
- [ ] Ajudar o zoológico com animais perdidos
- [ ] Melhorias de estilo, como roupas e veículos

## Créditos e licença

Mod feito por **CapraCoding**, com licença [MIT](LICENSE). Os créditos completos estão [na seção em inglês](#credits), e as partes feitas por outras pessoas mantêm as licenças delas.

portwatch-verify-jrfz2ymxcx3n
