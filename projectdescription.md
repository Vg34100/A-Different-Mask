mario64 but with majora's mask transformations

player:
standard platformer movement
good jump, decent aerial movement
ideally; wall jump, ground pound, a punch

the transformations:
i want each transformation to be unique

(1) the dart

ability charge - hold to charge, release to burst upward and enter a brief hover window (short glide + slow fall)
ability shoot - rapid dart projectile (short cooldown), light recoil
passive - prop hover reduces fall speed for a few seconds after a boost

location - giant tree forest
movement changes - slower walk, short hop, excellent midair steering during hover

(2) rockform

ability charge - a charged roll that can destroy walls
ability shoot - a sort of ground pound that can destroy floors or knock back things
passive - immune to fire

location - volcano, cavern
movement changes - very slow, straight up cant jump

(3) gecko
ability charge - cling / climb burst: hold to stick to wall, release to spring upward along the surface
ability shoot - tongue grapple: latch to points/enemies and pull toward them (or pull them slightly)
passive - can walk on walls and ceilings (reorients gravity while clinging)

location - mountain jungle?
movement changes - light, fast, low friction on ground; can transition into wall-running without falling

notes - gecko movement should feel acrobatic and precise, with midair control but weaker jump height

(4) penguin
ability charge - belly slide charge: hold to build speed, release to dash-slide forward
ability shoot - spin push: 360 knockback + small air-lift pop for nearby enemies (and a tiny upward pop for you)
passive - no slipping on ice, faster turning on snow

location - the snow, iceberg
movement changes - regular speed on land, very fast while sliding, small hop

inputs
- ability charge = Shift (hold/release)
- ability shoot = Left Click

design goal
- each form gets a distinct traversal identity and one combat utility, without adding more than 2 actives + 1 passive per form


collectables:
stars -
  few per kingdom


coins - 
  many per kindgom
  

health:
 player has 3 hit points, getting hit by anything makes you lost one hit point, get knocked back, invul frames, get back up
 if dies - (mario odyssey style) loses coins, respawns at check point
 bottomless pits = instant respawn

check-point:
  when passed by the player, will set a new respawn location in case of death
  
  
  
world mechanics
  
(1) Timed/moving Platforms
  Rise, fall, or rotate
(2) buttons/plates
(3) breakable props
create fence pillar or whatever that can just be broken by any damage dealing attack (player punch, dart projectile, rockform roll)
(4) bounce pad
(5) ladders
only usable by player


woodland mechanics (dart)
(1) wind columns
extends the darts hover
(2) seed switches
only hit by dart's projectiles, activates something
(4) seed pods
only hit by dart's projectiles, it spawns a temporary platform 
temporary platforms blink before disappearing
(3) leaf glide paths
circular formations, when passed allows dart to hover longer to reach further or to the next circular formation



volcano mechanics (rockform)
(1) crashed walls
 break via rockform roll only
 (2) fragile floors
 break via rockform ground pound only
 (3) lava floors
 can only be walked on without taking damage by rockform
 - if another other form is on it, takes damage, does the mario thing where they lose control and run around spartically, then give some time of invulnurability with control to get away before another damage would occur
 (4) heavy swithces
  only pressed by weight (rockform)
