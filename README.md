<p align="center">
  <img src="assets/banner.svg" alt="DynamicFPS-VI" width="100%"/>
</p>

# DynamicFPS-VI

In-game dynamic quality and density controller for **GTA VI** running on **VISE** (VI Script Extender), built to keep gameplay at a stable target FPS (`31 FPS` by default).

> [Versão em Português abaixo](#versão-em-português)

---

## English

### Status: v0.3 (pre-release)
- **On-screen HUD (new in v0.3):** Live panel with median FPS, state, `far_clip`, LOD, density and quality level. `F9` toggles it and the choice is saved.
- **Sustained-drop cuts only (new in v0.3):** Quality is cut only after a drop lasts `3s` (`1.5s` for large deficits), in smaller steps (`4%` to `30%`) with a `1.5s` pause after each cut.
- **Live frametime tracking:** Measures real frame time directly inside the game loop via `vise.on_tick(dt)`, averaged over a `4s` window.
- **Slow recovery:** Steps back up slowly (`6s` stable, `3s` cooldown, max `+4%` per step) to prevent stutter loops.
- **Full calibrated scaling (`0%` to `100%`):**
  - `0%` to `20%`: Crowd and traffic density (`50%` to `100%`) via native `PED` / `VEHICLE` multipliers.
  - `20%` to `70%`: `far_clip` (`500` to `5000`) via `VISE::_SET_TIMECYCLE_VAR_OVERRIDE`.
  - `35%` to `100%`: `lod_mult` (`0.30` to `1.00`), grass LOD, indirect lighting, and vehicle/ped LODs.
- **In-game VISE menu & clean exit:** Toggle on/off, adjust target FPS, check live stats (`far_clip`, `LOD`, `Pop`, active overrides), and automatically clear all overrides on unload.

> Pre-release: tested on a single machine (game build `1.0.2.1`). The real FPS gain with the controller off vs. on has not been measured yet.

### Installation
1. Install [VISE](https://github.com/letilav0/VISE) (`v0.8.0+`) in your runner folder.
2. Copy `scripts/dynamic_fps_vi.luau` into your VISE `scripts/` folder.
3. Launch the game normally (hot-reloads automatically when edited).

---

## Versão em Português

### Status: v0.3 (pré-lançamento)
- **Painel na tela (novo na v0.3):** Mostra ao vivo FPS mediano, estado, `far_clip`, LOD, densidade e nível. `F9` liga e desliga, e a escolha fica salva.
- **Corte só com queda sustentada (novo na v0.3):** Só reduz a qualidade depois de uma queda de `3s` (`1,5s` se o déficit for grande), em passos menores (`4%` a `30%`) e com pausa de `1,5s` após cada corte.
- **Leitura direta de quadros:** Mede o tempo real de cada quadro dentro do jogo via `vise.on_tick(dt)`, com média em janela de `4s`.
- **Subida lenta:** Sobe devagar (`6s` estável, `3s` de espera, máximo `+4%` por passo) para evitar efeito sanfona.
- **Escala calibrada completa (`0%` a `100%`):**
  - `0%` a `20%`: Densidade de pessoas e trânsito (`50%` a `100%`) pelas nativas do jogo.
  - `20%` a `70%`: `far_clip` (`500` a `5000`) via `VISE::_SET_TIMECYCLE_VAR_OVERRIDE`.
  - `35%` a `100%`: Detalhe (`lod_mult` de `0.30` a `1.00`), grama, luz indireta e LOD de veículos/pedestres.
- **Menu no VISE e saída limpa:** Permite ligar/desligar, mudar o FPS alvo, ver os valores ao vivo (`far_clip`, `LOD`, `Pop`, variáveis ativas) e limpa todos os overrides ao fechar ou descarregar.

> Pré-lançamento: testado em uma única máquina (build `1.0.2.1`). O ganho real de FPS com o controle ligado e desligado ainda não foi medido.

### Instalação
1. Instale o [VISE](https://github.com/letilav0/VISE) (`v0.8.0+`) na pasta do seu runner.
2. Copie `scripts/dynamic_fps_vi.luau` para a pasta `scripts/` do VISE.
3. Abra o jogo normalmente (recarrega sozinho ao salvar alterações).
