<p align="center">
  <img src="assets/banner.svg" alt="DynamicFPS-VI" width="100%"/>
</p>

# DynamicFPS-VI

In-game dynamic quality and density controller for **GTA VI** running on **VISE** (VI Script Extender), built to keep gameplay at a stable target FPS (`31 FPS` by default).

> [Versão em Português abaixo](#versão-em-português)

---

## English

### Status: v0.4 (pre-release)

<p align="center">
  <img src="assets/cut-order-en.svg" alt="Cut order: far clip first, LOD second, crowd and traffic last" width="100%"/>
</p>

- **New cut order (new in v0.4):** `far_clip` drops first and fastest, LOD follows, and crowd and traffic are only touched after both are at their minimum.
- **On-screen HUD:** Live panel with median FPS, state, `far_clip`, LOD, density and quality level. `F9` toggles it and the choice is saved.
- **Sustained-drop cuts only:** Quality is cut only after a drop lasts `3s` (`1.5s` for large deficits), in smaller steps (`4%` to `30%`) with a `1.5s` pause after each cut.
- **Live frametime tracking:** Measures real frame time directly inside the game loop via `vise.on_tick(dt)`, averaged over a `4s` window.
- **Slow recovery:** Steps back up slowly (`6s` stable, `3s` cooldown, max `+4%` per step) to prevent stutter loops.
- **Full calibrated scaling (quality level `0%` to `100%`, starts at `47%`):**
  - `100%` to `35%`: `far_clip` (`5000` to `500`) via `VISE::_SET_TIMECYCLE_VAR_OVERRIDE`.
  - `80%` to `15%`: `lod_mult` (`1.00` to `0.30`), grass LOD, indirect lighting, and vehicle/ped LODs.
  - `15%` to `0%`: Crowd and traffic density (`100%` to `50%`) via native `PED` / `VEHICLE` multipliers.
- **In-game VISE menu & clean exit:** Toggle on/off, adjust target FPS, check live stats (`far_clip`, `LOD`, `Pop`, active overrides), and automatically clear all overrides on unload.

> Pre-release: tested on a single machine (game build `1.0.2.1`). The real FPS gain with the controller off vs. on has not been measured yet.

### Installation
1. Install [VISE](https://github.com/letilav0/VISE) (`v0.8.0+`) in your runner folder.
2. Copy `scripts/dynamic_fps_vi.luau` into your VISE `scripts/` folder.
3. Launch the game normally (hot-reloads automatically when edited).

---

## Versão em Português

### Status: v0.4 (pré-lançamento)

<p align="center">
  <img src="assets/cut-order-pt.svg" alt="Ordem dos cortes: far clip primeiro, LOD depois, população por último" width="100%"/>
</p>

- **Nova ordem dos cortes (novo na v0.4):** O `far_clip` cai primeiro e mais rápido, o LOD vem depois, e pessoas e trânsito só são reduzidos quando os dois já estão no mínimo.
- **Painel na tela:** Mostra ao vivo FPS mediano, estado, `far_clip`, LOD, densidade e nível. `F9` liga e desliga, e a escolha fica salva.
- **Corte só com queda sustentada:** Só reduz a qualidade depois de uma queda de `3s` (`1,5s` se o déficit for grande), em passos menores (`4%` a `30%`) e com pausa de `1,5s` após cada corte.
- **Leitura direta de quadros:** Mede o tempo real de cada quadro dentro do jogo via `vise.on_tick(dt)`, com média em janela de `4s`.
- **Subida lenta:** Sobe devagar (`6s` estável, `3s` de espera, máximo `+4%` por passo) para evitar efeito sanfona.
- **Escala calibrada completa (nível de qualidade de `0%` a `100%`, começa em `47%`):**
  - `100%` a `35%`: `far_clip` (`5000` a `500`) via `VISE::_SET_TIMECYCLE_VAR_OVERRIDE`.
  - `80%` a `15%`: Detalhe (`lod_mult` de `1.00` a `0.30`), grama, luz indireta e LOD de veículos/pedestres.
  - `15%` a `0%`: Densidade de pessoas e trânsito (`100%` a `50%`) pelas nativas do jogo.
- **Menu no VISE e saída limpa:** Permite ligar/desligar, mudar o FPS alvo, ver os valores ao vivo (`far_clip`, `LOD`, `Pop`, variáveis ativas) e limpa todos os overrides ao fechar ou descarregar.

> Pré-lançamento: testado em uma única máquina (build `1.0.2.1`). O ganho real de FPS com o controle ligado e desligado ainda não foi medido.

### Instalação
1. Instale o [VISE](https://github.com/letilav0/VISE) (`v0.8.0+`) na pasta do seu runner.
2. Copie `scripts/dynamic_fps_vi.luau` para a pasta `scripts/` do VISE.
3. Abra o jogo normalmente (recarrega sozinho ao salvar alterações).
