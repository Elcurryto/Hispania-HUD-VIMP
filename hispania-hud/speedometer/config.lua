-- hispania-speedometer: what the server's players get. `restart hispania-speedometer` in the server window sends a change.
SpeedConfig = {}

-- 'kmh' or 'mph'.
SpeedConfig.Units = 'kmh'

-- Where it sits: 'bottom-right' (default), 'bottom-left', 'bottom-center'. Offsets in pixels of a 1080p screen
-- (bottom-left sits above VI:MP's badge and chat by default).
SpeedConfig.Position = 'bottom-right'
SpeedConfig.OffsetX = 40
SpeedConfig.OffsetY = 40

-- Size: 1 is about 340 px on a 1080p screen.
SpeedConfig.Scale = 0.75

-- Also for passengers (false: only whoever drives).
SpeedConfig.Passengers = false

-- How often the game tells the page (ms); the page glides between them.
SpeedConfig.UpdateMs = 60

-- The accent colour (the arc and the shift light), as CSS. Gualda by default.
SpeedConfig.Accent = '#ffc400'

-- The text of the number plate under the dial (empty: no plate). Up to ~12 characters.
SpeedConfig.Plate = 'HISPANIA'
