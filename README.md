<p align="center">
  <img src="assets/banner.svg" alt="DynamicFPS-VI" width="100%"/>
</p>

# DynamicFPS-VI

Automatic quality control for **GTA VI** on PC, running on **VISE** (VI Script Extender). When the FPS drops, it lowers draw distance and detail. When there is room again, it raises them back.

> [Versão em Português abaixo](#versão-em-português)

---

## English

### Status: v0.6.4 (beta)

<p align="center">
  <img src="assets/cut-order-en.svg" alt="Cut order: far clip first, LOD second, crowd and traffic last" width="100%"/>
</p>

- **Clear cut order:** draw distance (`far_clip`) drops first, detail (LOD) second. Crowd and traffic are only touched when both are already at their minimum.
- **Reacts to real drops, not to stutters:** it cuts after the FPS stays low for about 2 seconds (1 second for big drops) and raises quality slowly.
- **Two profiles:** `Standard` and `Low-end PC` (experimental).
- **On-screen panel:** live FPS, draw distance, LOD, crowd and quality level. `F1` shows or hides it.
- **In-game menu:** press `F3` and open DynamicFPS-VI to change the profile, the target FPS (25 to 60) or the hotkeys, or to turn the mod off.
- **No game files changed:** it is a single script. Turning it off in the menu clears its overrides.

### Profiles

| | Standard | Low-end PC (experimental) |
|---|---|---|
| Default target FPS | 31 | 27 |
| Draw distance (`far_clip`) | 500 to 5000 | 50 to 250 |
| Detail (`lod_mult`) | 0.30 to 1.00 | 0.05 to 1.00 |
| Crowd and traffic setting | 50% to 100% | 10% to 100% |

The profile, the target FPS, the panel choice and the hotkeys are saved.

**Tip:** if you use an FPS cap, set the target at or slightly below it. With a 30 FPS cap, use 29.

### Test results

Downtown Vice City, same 60-second route, average of 3 runs each, 32 FPS cap. Measured with v0.5.1, which uses the same values as the current Standard profile.

| Version | Average FPS | Time below 29 FPS | Frames over 50 ms, per minute |
|---|---|---|---|
| Maximum quality, fixed | 27.6 | 92% | 47 |
| **DynamicFPS-VI** | **31.8** | **0.3%** | **8** |
| Minimum quality, fixed | 32.0 | 0% | 7 |

With a 60 FPS cap, on the same kind of route, the lowest quality of the Low-end PC profile averaged 42.9 FPS, against 36.7 for the lowest quality of Standard.

Both measurements above were made before the crowd and traffic cut worked, so they only show the effect of draw distance and detail.

**Crowd and traffic cut (v0.6.4).** Same route, 60 FPS cap, draw distance and detail fixed at the Standard minimum:

| Crowd and traffic setting | People loaded | Cars loaded | Average FPS |
|---|---|---|---|
| 100%, no cut (2 runs) | 404 | 204 | 36.3 |
| 50%, Standard minimum (1 run) | 379 | 114 | 37.1 |
| 10%, Low-end PC minimum (2 runs) | 170 | 86 | 39.0 |

The setting is not the share of people and cars that stay. At 50%, cars dropped by about 44% and people almost did not change. At 10%, both dropped by about 58%.

Tested on **one PC only**: Ryzen 5 5600, RTX 5060, 32 GB RAM. Your results can be different. Benchmark tool: [VIrage](https://github.com/VIrage-bench/VIrage).

### Known limits

- Very heavy scenes can stay below the target even at minimum quality.
- It reacts after a drop starts, so it cannot prevent the drop itself.
- Low-end PC had only a few minutes of normal play. Its automatic cuts were tested in simulation only. The 10% crowd setting was tested in game, but with the draw distance and detail of Standard. With draw distance at 50, things can pop in close to you when driving fast.
- While the mod is on, it also turns off bloom, lens flares, chromatic aberration and screen-space reflections on opaque surfaces.
- Another mod that changes draw distance, LOD or crowd density can conflict with it.

### Requirements

- Unofficial PC version of GTA VI, game build `1.0.2.1`.
- [VISE](https://github.com/letilav0/VISE) `v0.8.0` or newer. Tested in game on `v0.8.0` only.

### Installation

1. Install VISE.
2. Copy `scripts/dynamic_fps_vi.luau` into the `scripts/` folder of VISE.
3. Start the game. The panel appears at the top left.

To uninstall, delete the file.

### Feedback

Please open an issue with your CPU, GPU, RAM, the profile you used and what happened. If you can, add the lines of `vise.log` that contain `[DynamicFPS-VI]`. Do not post the whole log: it can show folder names of your PC.

### Credits and license

By Bruno da Silva Santos (bnoeu). Made with help from AI (OpenBot). Runs on [VISE](https://github.com/letilav0/VISE) by letilav0.

Released under the [MIT License](LICENSE). Not affiliated with Rockstar Games or Take-Two Interactive.

---

## Versão em Português

### Status: v0.6.4 (beta)

<p align="center">
  <img src="assets/cut-order-pt.svg" alt="Ordem dos cortes: far clip primeiro, LOD depois, população por último" width="100%"/>
</p>

Controle automático de qualidade para o **GTA VI** no PC, usando o **VISE**. Quando o FPS cai, ele reduz a distância de visão e o detalhe. Quando sobra desempenho, sobe tudo de volta.

- **Ordem clara dos cortes:** a distância de visão (`far_clip`) cai primeiro e o detalhe (LOD) depois. Pessoas e trânsito só são reduzidos quando os dois já estão no mínimo.
- **Reage a quedas de verdade, não a travadinhas:** corta quando o FPS fica baixo por cerca de 2 segundos (1 segundo em quedas grandes) e sobe a qualidade devagar.
- **Dois perfis:** `Standard` e `Low-end PC` (experimental).
- **Painel na tela:** FPS, distância de visão, LOD, população e nível de qualidade ao vivo. `F1` mostra ou esconde.
- **Menu no jogo:** aperte `F3` e abra DynamicFPS-VI para trocar o perfil, mudar o FPS alvo (25 a 60), trocar as teclas de atalho ou desligar o mod.
- **Nenhum arquivo do jogo é alterado:** é um script só. Ao desligar no menu, os ajustes dele são removidos.

### Perfis

| | Standard | Low-end PC (experimental) |
|---|---|---|
| FPS alvo padrão | 31 | 27 |
| Distância de visão (`far_clip`) | 500 a 5000 | 50 a 250 |
| Detalhe (`lod_mult`) | 0,30 a 1,00 | 0,05 a 1,00 |
| Ajuste de pessoas e trânsito | 50% a 100% | 10% a 100% |

O perfil, o FPS alvo, a escolha do painel e as teclas ficam salvos.

**Dica:** se você usa limite de FPS, deixe o alvo igual ou um pouco abaixo dele. Com limite de 30, use 29.

### Resultados dos testes

Centro de Vice City, mesmo trajeto de 60 segundos, média de 3 rodadas de cada, limite de 32 FPS. Medido com a v0.5.1, que usa os mesmos valores do perfil Standard atual.

| Versão | FPS médio | Tempo abaixo de 29 FPS | Quadros acima de 50 ms, por minuto |
|---|---|---|---|
| Qualidade máxima fixa | 27,6 | 92% | 47 |
| **DynamicFPS-VI** | **31,8** | **0,3%** | **8** |
| Qualidade mínima fixa | 32,0 | 0% | 7 |

Com limite de 60 FPS, no mesmo tipo de trajeto, a qualidade mínima do Low-end PC teve média de 42,9 FPS, contra 36,7 da mínima do Standard.

As duas medições acima são de antes de o corte de pessoas e trânsito funcionar, então mostram só o efeito da distância de visão e do detalhe.

**Corte de pessoas e trânsito (v0.6.4).** Mesmo trajeto, limite de 60 FPS, distância de visão e detalhe fixos no mínimo do Standard:

| Ajuste de pessoas e trânsito | Pessoas carregadas | Carros carregados | FPS médio |
|---|---|---|---|
| 100%, sem corte (2 rodadas) | 404 | 204 | 36,3 |
| 50%, mínimo do Standard (1 rodada) | 379 | 114 | 37,1 |
| 10%, mínimo do Low-end PC (2 rodadas) | 170 | 86 | 39,0 |

O ajuste não é a parte de pessoas e carros que sobra. Em 50%, os carros caíram cerca de 44% e as pessoas quase não mudaram. Em 10%, os dois caíram cerca de 58%.

Testado em **um único PC**: Ryzen 5 5600, RTX 5060, 32 GB de RAM. Seu resultado pode ser diferente. Ferramenta de medição: [VIrage](https://github.com/VIrage-bench/VIrage).

### Limites conhecidos

- Cenas muito pesadas podem ficar abaixo do alvo mesmo na qualidade mínima.
- Ele reage depois que a queda começa, então não impede a queda em si.
- O Low-end PC teve só alguns minutos de jogo normal. Os cortes automáticos dele só foram testados em simulação. O ajuste de 10% de pessoas e trânsito foi testado no jogo, mas com a distância de visão e o detalhe do Standard. Com a distância de visão em 50, objetos podem aparecer em cima da hora ao dirigir rápido.
- Com o mod ligado, também ficam desligados: bloom, reflexos de lente, aberração cromática e reflexos de tela em superfícies opacas.
- Outro mod que mude distância de visão, LOD ou população pode entrar em conflito.

### Requisitos

- Versão não oficial de GTA VI para PC, build `1.0.2.1`.
- [VISE](https://github.com/letilav0/VISE) `v0.8.0` ou mais novo. Testado no jogo só com a `v0.8.0`.

### Instalação

1. Instale o VISE.
2. Copie `scripts/dynamic_fps_vi.luau` para a pasta `scripts/` do VISE.
3. Abra o jogo. O painel aparece no canto superior esquerdo.

Para desinstalar, apague o arquivo.

### Relatos

Abra uma issue com processador, placa de vídeo, memória, o perfil usado e o que aconteceu. Se puder, inclua as linhas do `vise.log` que contêm `[DynamicFPS-VI]`. Não poste o log inteiro: ele pode mostrar nomes de pastas do seu PC.

### Créditos e licença

Por Bruno da Silva Santos (bnoeu). Feito com ajuda de IA (OpenBot). Roda no [VISE](https://github.com/letilav0/VISE), de letilav0.

Publicado sob a [licença MIT](LICENSE). Sem ligação com a Rockstar Games ou a Take-Two Interactive.
