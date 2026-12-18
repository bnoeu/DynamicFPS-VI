<p align="center">
  <img src="assets/banner.svg" alt="DynamicFPS-VI" width="100%"/>
</p>

# DynamicFPS-VI

In-game dynamic quality and density controller for **GTA VI** running on **VISE** (VI Script Extender), built to keep gameplay at a stable target FPS (`31 FPS` by default).

> [Versão em Português abaixo](#versão-em-português)

---

## English

### Status: v0.1 (Luau Foundation)
- **Live frametime tracking:** Measures real frame time directly inside the game loop via `vise.on_tick(dt)` with a `1.5s` median window.
- **Fast cut, slow recovery:** Cuts quality quickly below `29 FPS` and steps back up slowly (`6s` stable, `3s` cooldown, max `+4%` per step) to prevent stutter loops.
- **Dynamic crowd & traffic density (`50%` to `100%`):** Scales pedestrian and vehicle multipliers per frame using native RAGE calls (`PED::SET_PED_DENSITY_MULTIPLIER_THIS_FRAME`, `VEHICLE::SET_VEHICLE_DENSITY_MULTIPLIER_THIS_FRAME`).
- **In-game VISE menu:** Toggle on/off, adjust target FPS, and check live level/density from VISE's Mods menu.

### Roadmap (v0.2)
- Add a lightweight `.asi` (C++) plugin using the VISE SDK for direct in-memory `far_clip` (`500 -> 5000`) and `lod_mult` (`0.30 -> 1.00`) scaling, since VISE Luau's `vise.memory` API is read-only.

### Installation
1. Install [VISE](https://github.com/letilav0/VISE) (`v0.8.0+`) in your runner folder.
2. Copy `scripts/dynamic_fps_vi.luau` into your VISE `scripts/` folder.
3. Launch the game normally.

---

## Versão em Português

### Status: v0.1 (Base em Luau)
- **Leitura direta de quadros:** Mede o tempo real de cada quadro dentro do jogo via `vise.on_tick(dt)` com janela mediana de `1,5s`.
- **Corte rápido, subida lenta:** Reduz o nível rápido abaixo de `29 FPS` e sobe devagar (`6s` estável, `3s` de espera, máximo `+4%` por passo) para evitar efeito sanfona.
- **Densidade dinâmica de pessoas e trânsito (`50%` a `100%`):** Ajusta os multiplicadores de pedestres e veículos quadro a quadro pelas nativas do jogo.
- **Menu no VISE:** Permite ligar/desligar, mudar o FPS alvo e ver o status ao vivo direto no menu de Mods do VISE.

### Próxima etapa (v0.2)
- Adicionar um plugin `.asi` (C++) usando o SDK do VISE para controlar `far_clip` (`500 -> 5000`) e `lod_mult` (`0.30 -> 1.00`) direto na memória, já que o Luau no VISE só permite leitura de memória (`vise.memory`).

### Instalação
1. Instale o [VISE](https://github.com/letilav0/VISE) (`v0.8.0+`) na pasta do seu runner.
2. Copie `scripts/dynamic_fps_vi.luau` para a pasta `scripts/` do VISE.
3. Abra o jogo normalmente.
