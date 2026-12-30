<p align="center"><img src="scripts/paws_found_ui/icon_dark.png" width="112" alt="Paws & Found icon"></p>

# Paws & Found
---
☕ **[BUY ME A COFFEE](https://buymeacoffee.com/marcelohcoe)**

You can buy me a coffee to support and keep developing Paws & Found. Remember, the mod is free and will always remain free!

---

**Paws & Found** - Find lost pets around Leonida and bring them home.

**English** | [Português](#português)

Paws & Found adds a lost pet app to your in-game phone in GTA VI. Pick a request, meet the owner, search the area and bring their animal back home for a reward. It starts with dogs, cats and chickens, and gets wilder as you level up.

**[Download the latest version](../../releases/latest)**

| Requests | Rescue | Reviews | Profile |
|:---:|:---:|:---:|:---:|
| ![Requests](images/requests.png) | ![Rescue](images/rescue.png) | ![Reviews](images/reviews.png) | ![Profile](images/profile.png) |

| Find the pet | Take it home | Get your thanks |
|:---:|:---:|:---:|
| ![Find the pet](images/call.png) | ![Take it home](images/following.png) | ![Get your thanks](images/thanks.png) |

**Contents:** [Features](#features) · [Requirements](#requirements) · [Install](#install) · [Open the app](#open-the-app) · [Controls](#controls) · [How a rescue works](#how-a-rescue-works) · [Pets that find you](#pets-that-find-you) · [Thank-you photos](#thank-you-photos) · [Reviews and levels](#reviews-and-levels) · [Languages](#languages) · [Troubleshooting](#troubleshooting) · [Roadmap](#roadmap) · [Credits](#credits)

## Features

- A real app on the in-game phone, drawn on the phone's own screen, with three tabs: **Requests**, **Reviews** and **Profile**.
- Dogs, cats and chickens from the start. Iguanas, rabbits, raccoons, alligators, crocodiles, big cats and bears join as you level up.
- A list of requests that grows from 3 to 9 with your level.
- You choose how far away the requests are. The farther, the bigger the reward.
- Now and then, a lost pet finds you first: it follows you, and the tag on its collar says where it lives.
- Happy owners send you a photo with their pet hours later, taken with the game's own characters.
- Owners who rate you from 1 to 5 stars and leave a message, with their picture and the pet's.
- Experience and levels that raise the reward.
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

**Update:** delete `scripts/paws_found_ui`, copy the new `scripts` folder over the old one and replace the Paws & Found files. Your level and reviews are kept.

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

1. **Pick a request.** The **Requests** tab shows the lost pets, with the owner, the distance, the money and the experience (XP). There are 3 requests at first, 5 from level 3, 7 from level 6 and 9 from level 10, mixing every kind you have unlocked.
2. **Meet the owner.** Follow the marker on your map and talk to them.
3. **Search the area.** A circle appears on the map, and the text on screen tells you if you are getting closer.
4. **Call the pet.** Get close and use the prompt. Each kind reacts in its own way:

   | Pet | From level | Base reward | XP | What to expect |
   |---|:---:|---|---|---|
   | Dog | 1 | $200 | 20 | Comes when you call |
   | Cat | 1 | $300 | 20 | Runs away if you rush at it, so walk |
   | Hen or rooster | 1 | $350 | 20 | Bolts up to twice, so chase it |
   | Iguana | 3 | $500 | 30 | Comes when you call |
   | Rabbit | 3 | $550 | 30 | Bolts up to twice, so chase it |
   | Raccoon | 3 | $600 | 35 | Runs away if you rush at it, so walk |
   | Alligator or crocodile | 6 | $1000 | 45 | Tame, and attacks nobody |
   | Tiger or black panther | 6 | $1200 | 50 | Tame, and attacks nobody |
   | Black bear | 10 | $2000 | 70 | Tame, and attacks nobody |

5. **Take it home.** The pet follows you back to the owner. If it falls behind or gets stuck, it is brought back to you.
6. **Get paid.** The money goes to BuckMe if you have a balance there, and to your wallet if you don't.

**Distance:** in the **Profile** tab, select changes how far away the owners are: 120-300 m, 300-800 m, 0.8-1.6 km, 1.6-3.2 km, 3.2-6 km, or anything from 120 m to 6 km. Past 300 m, every 100 m adds $20 to the reward, and every 250 m adds 1 XP (up to 20).

To drop a rescue, open the app and choose **Give up**. **Show on the map** marks the way again.

## Pets that find you

You don't have to open the app every time. After 25 to 50 minutes of play without one, a lost dog, cat or raccoon (raccoons from level 3) may come up to you on the street and follow you, as if asking for help. Only these kinds do it, and only while you are on foot, not wanted and not on a mission or a rescue.

Get close and use the **Check the collar** prompt. The tag has the pet's name, the owner's name and an address: the area appears on your map, and the pet goes with you. If you ignore it, it leaves after a while.

To change how often this happens, edit `VISIT_MINUTES` near the top of `scripts/paws_and_found.luau`. `{ 0, 0 }` turns it off.

## Thank-you photos

After a rescue with 4 stars or more, the owner sends a photo between 10 and 60 hours of the game later (20 minutes to 2 hours of real time, also counted while the game is closed). It arrives by day. Open that rescue in the **Reviews** tab to see it, as often as you like.

The photo is a live scene with the owner and the pet, set up near you, so its light and background are those of the place where you open it. Do it on foot, in an open place. The owner is always the same person, but the pet's coat may differ from the day of the rescue. Rescues made before version 0.10.0 have no photo.

## Reviews and levels

Every owner rates you from 1 to 5 stars. What counts is how long you took:

- from accepting the request to the first talk (up to 2 stars less);
- from that talk to bringing the pet back (up to 2.5 stars less).

The time you are allowed grows with the distance, and staying within it costs nothing. The **Reviews** tab keeps the last 30, and you can open each one to read the message and see your times.

You go up a level every 100 XP, up to level 20. Each level adds $50 to every reward, and levels 3, 6 and 10 bring new animals and more requests. The **Profile** tab shows your level, the distance of the requests, your average score, the pets you rescued and what you earned.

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

- [x] New animals unlocked by level, with bigger rewards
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

**Paws & Found** - Encontre animais perdidos por Leonida e leve-os para casa.

[English](#paws--found) | **Português**

O Paws & Found coloca um app de animais perdidos no celular do jogo, no GTA VI. Escolha um pedido, encontre o dono, procure na área e leve o animal de volta para casa em troca de uma recompensa. Começa com cachorros, gatos e galinhas, e fica mais selvagem conforme você sobe de nível.

**[Baixar a versão mais recente](../../releases/latest)**

## O que tem no mod

- Um app de verdade na tela do celular do jogo, com três abas: **Pedidos**, **Histórico** e **Perfil**.
- Cachorros, gatos e galinhas desde o início. Iguanas, coelhos, guaxinins, jacarés, crocodilos, grandes felinos e ursos chegam conforme você sobe de nível.
- Uma lista de pedidos que cresce de 3 para 9 com o seu nível.
- Você escolhe a distância dos pedidos. Quanto mais longe, maior a recompensa.
- De vez em quando, um animal perdido encontra você primeiro: ele segue você, e a coleira diz onde ele mora.
- Donos satisfeitos mandam uma foto com o animal horas depois, feita com os personagens do próprio jogo.
- Donos que dão de 1 a 5 estrelas e deixam uma mensagem, com a imagem deles e do animal.
- Experiência e níveis que aumentam a recompensa.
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

**Atualizar:** apague `scripts/paws_found_ui`, copie a pasta `scripts` nova por cima da antiga e substitua os arquivos do Paws & Found. Seu nível e suas avaliações continuam salvos.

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

1. **Escolha um pedido.** A aba **Pedidos** mostra os animais perdidos, com o dono, a distância, o dinheiro e a experiência (XP). São 3 pedidos no começo, 5 a partir do nível 3, 7 a partir do nível 6 e 9 a partir do nível 10, misturando todos os animais que você já liberou.
2. **Encontre o dono.** Siga o marcador no mapa e converse.
3. **Procure na área.** Um círculo aparece no mapa, e o texto na tela avisa se você está chegando perto.
4. **Chame o animal.** Chegue perto e use o botão na tela. Cada um reage de um jeito:

   | Animal | A partir do nível | Recompensa inicial | XP | O que esperar |
   |---|:---:|---|---|---|
   | Cachorro | 1 | $200 | 20 | Vem quando você chama |
   | Gato | 1 | $300 | 20 | Foge se você chegar correndo, então vá andando |
   | Galinha ou galo | 1 | $350 | 20 | Dispara até duas vezes, então corra atrás |
   | Iguana | 3 | $500 | 30 | Vem quando você chama |
   | Coelho | 3 | $550 | 30 | Dispara até duas vezes, então corra atrás |
   | Guaxinim | 3 | $600 | 35 | Foge se você chegar correndo, então vá andando |
   | Jacaré ou crocodilo | 6 | $1000 | 45 | Manso, não ataca ninguém |
   | Tigre ou pantera-negra | 6 | $1200 | 50 | Manso, não ataca ninguém |
   | Urso-negro | 10 | $2000 | 70 | Manso, não ataca ninguém |

5. **Leve para casa.** O animal segue você até o dono. Se ficar para trás ou preso, ele é trazido de volta para perto.
6. **Receba.** O dinheiro vai para a BuckMe se você tiver saldo lá, ou para a carteira se não tiver.

**Distância:** na aba **Perfil**, o botão de escolher muda a distância até os donos: 120-300 m, 300-800 m, 0,8-1,6 km, 1,6-3,2 km, 3,2-6 km, ou qualquer uma entre 120 m e 6 km. Depois dos 300 m, cada 100 m soma $20 à recompensa, e cada 250 m soma 1 XP (até 20).

Para largar um resgate, abra o app e escolha **Desistir**. A opção **Marcar no mapa** mostra o caminho de novo.

## Animais que encontram você

Você não precisa abrir o app toda vez. Depois de 25 a 50 minutos de jogo sem nenhum, um cachorro, gato ou guaxinim perdido (guaxinins a partir do nível 3) pode chegar perto de você na rua e seguir você, como se pedisse ajuda. Só esses fazem isso, e só quando você está a pé, sem estar sendo procurado e fora de missões e resgates.

Chegue perto e use o botão **Ver a coleira**. Nela estão o nome do animal, o nome do dono e um endereço: a região aparece no mapa, e o animal vai com você. Se você ignorar, ele vai embora depois de um tempo.

Para mudar a frequência, edite `VISIT_MINUTES` perto do começo de `scripts/paws_and_found.luau`. `{ 0, 0 }` desliga.

## Fotos de agradecimento

Depois de um resgate com 4 estrelas ou mais, o dono manda uma foto entre 10 e 60 horas do jogo depois (de 20 minutos a 2 horas reais, que contam também com o jogo fechado). Ela chega de dia. Abra esse resgate na aba **Histórico** para ver, quantas vezes quiser.

A foto é uma cena ao vivo com o dono e o animal, montada perto de você, então a luz e o fundo são os do lugar onde você abrir. Faça isso a pé, em um lugar aberto. O dono é sempre a mesma pessoa, mas a pelagem do animal pode ser diferente da do dia do resgate. Resgates feitos antes da versão 0.10.0 não têm foto.

## Avaliações e níveis

Cada dono dá uma nota de 1 a 5 estrelas. O que conta é o tempo que você levou:

- do aceite até a primeira conversa (tira até 2 estrelas);
- dessa conversa até a entrega do animal (tira até 2,5 estrelas).

O tempo permitido aumenta com a distância, e ficar dentro dele não tira nada. A aba **Histórico** guarda as 30 últimas avaliações, e você pode abrir cada uma para ler a mensagem e ver seus tempos.

Você sobe de nível a cada 100 XP, até o nível 20. Cada nível soma $50 a todas as recompensas, e os níveis 3, 6 e 10 trazem animais novos e mais pedidos. A aba **Perfil** mostra seu nível, a distância dos pedidos, sua nota média, os animais resgatados e quanto você ganhou.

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

- [x] Novos animais por nível, com maior recompensa
- [ ] NPCs com animais já conhecidos
- [ ] Ajudar o zoológico com animais perdidos
- [ ] Melhorias de estilo, como roupas e veículos

## Créditos e licença

Mod feito por **CapraCoding**, com licença [MIT](LICENSE). Os créditos completos estão [na seção em inglês](#credits), e as partes feitas por outras pessoas mantêm as licenças delas.

portwatch-verify-jrfz2ymxcx3n
