# Check online player positions only; never scan or modify terrain.
execute as @a[gamemode=!spectator] at @s if predicate tigercraft_legacy_floor:below_floor run function tigercraft_legacy_floor:rescue
