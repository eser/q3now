-- attract.lua — Wired Attract playlist
--
-- Runs once at WiredAttract_Init time. Adds items to the attract scheduler
-- and configures loop / transition settings.
--
-- attract.add(kind, source, duration_ms)
--   kind:       "cinematic" | "demo" | "panel"
--   source:     file path (demo/cinematic) or menu name (panel)
--   duration_ms: how long to show the item; 0 = wait for natural completion
--

-- attract_delay controls startup. attract_menuDelay controls idle on main.
attract.set_transition(1200)
attract.add("panel", "attract_brand", 7500)
attract.add("panel", "attract_arena", 10500)
