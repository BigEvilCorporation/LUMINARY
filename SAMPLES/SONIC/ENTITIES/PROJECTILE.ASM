; ============================================================================================
; LUMINARY - a game engine and framework for the SEGA Mega Drive
; ============================================================================================
; Matt Phillips - Big Evil Corporation Ltd - 1st January 2027
; ============================================================================================
; PROJECTILE.ASM - Animated projectile that reacts to velocity and acceleration.
;                  Auto-despawns when off screen.
; ============================================================================================

PROJECTILE_ENT_ID_START equ 0x2000
__PROJECTILE_ENT_ID = PROJECTILE_ENT_ID_START

    ; ======================================
    ; Defines a projectile type with a sprite
    ; sheet, animation, and palette
    ; ======================================
    ; name         - Projectile name (used for PROJECTILE_SPAWN)
    ; sprite_sheet - Sprite sheet
    ; sprite_anim  - Sprite anim
    ; palette_idx  - Palette id
    ; ======================================
PROJECTILE_DEFINE: macro name,sprite_sheet,sprite_anim,palette_idx
    ENTITY_SPAWN_DATA PROJECTILE_\name\_SpawnData,__PROJECTILE_ENT_ID
    ; SDProjectile
    dc.l   0x0                          ; SDProjectile_VelX
    dc.l   0x0                          ; SDProjectile_VelY
    dc.l   0x0                          ; SDProjectile_AccelX
    dc.l   0x0                          ; SDProjectile_AccelY
    ; SDSprite
    dc.l   0                            ; SDSprite_Actor
    dc.l   \sprite_sheet                ; SDSprite_Sheet
    dc.l   \sprite_anim                 ; SDSprite_Animation
    dc.b   \palette_idx                 ; SDSprite_PaletteSlotIdx
    dc.b   0                            ; SDSprite_DrawPriority
    dc.b   0                            ; SDSprite_StateFlags
    even
__PROJECTILE_ENT_ID = __PROJECTILE_ENT_ID+1 ; Next id
    endm

    ; ======================================
    ; Spawns a projectile
    ; Do not use a6 as input param
    ; ======================================
    ; In:
    ;  name          Projectile name
    ;  posX.w        X centre (sprite space)
    ;  posY.w        Y centre (sprite space)
    ;  velX.l        Initial velocity X
    ;  velY.l        Initial velocity Y
    ;  accelX.l      Initial acceleration X
    ;  accelY.l      Initial acceleration Y
    ; Out:
    ;  result        Address of spawned entity
    ; ======================================
PROJECTILE_SPAWN: macro name,posX,posY,velX,velY,accelX,accelY,result
    PUSHM.L d0-d7/a0-a5
    move.w \posX, d0
    move.w \posY, d1
    move.w #0x0, d2
    move.w #0x0, d3
    lea    EProjectile_TypeDesc, a0
    lea    PROJECTILE_\name\_SpawnData, a1
    bsr    ENT_SpawnEntity
    move.l a0, a6
    POPM.L d0-d7/a0-a5
    move.l \velX, EProjectile_VelX(a6)
    move.l \velY, EProjectile_VelY(a6)
    move.l \accelX, EProjectile_AccelX(a6)
    move.l \accelY, EProjectile_AccelY(a6)
    move.l a6, \result
    endm

; Projectile constants
EPROJECTILE_DESPAWN_DIST_X      equ VDP_SCREEN_WIDTH_PX*2
EPROJECTILE_DESPAWN_DIST_Y      equ VDP_SCREEN_HEIGHT_PX*2

; Projectile spawn data
    ENTITY_SPAWN_DATA_BEGIN EProjectile
SDProjectile_VelX                    rs.l 1
SDProjectile_VelY                    rs.l 1
SDProjectile_AccelX                  rs.l 1
SDProjectile_AccelY                  rs.l 1
    ENTITY_SPAWN_DATA_END

; Projectile entity
    ENTITY_BEGIN EProjectile
EProjectile_VelX                     rs.l 1
EProjectile_VelY                     rs.l 1
EProjectile_AccelX                   rs.l 1
EProjectile_AccelY                   rs.l 1
    ENT_COMPONENT ECSprite
    ENTITY_END

EProjectile_Initialise:
    ; ======================================
    ; EProjectile constructor
    ; ======================================
	; a0   Entity
    ; a1   Entity spawn data
    ; ======================================

    move.l SDProjectile_VelX(a1), EProjectile_VelX(a0)
    move.l SDProjectile_VelY(a1), EProjectile_VelY(a0)
    move.l SDProjectile_AccelX(a1), EProjectile_AccelX(a0)
    move.l SDProjectile_AccelY(a1), EProjectile_AccelY(a0)

    rts

EProjectile_Shutdown:
    rts

EProjectile_Update:
    ; ======================================
    ; ECrabProjectile movement path update
    ; ======================================
	; a0   Entity
    ; ======================================
    
    ; Move
    move.l EProjectile_VelX(a0), d0
    move.l EProjectile_VelY(a0), d1
    move.l EProjectile_AccelX(a0), d3
    move.l EProjectile_AccelY(a0), d4
    add.l  d3, d0
    add.l  d4, d1
    move.l d0, EProjectile_VelX(a0)
    move.l d1, EProjectile_VelY(a0)
    add.l  d0, Entity_PosX(a0)
    add.l  d1, Entity_PosY(a0)

    ; If out of camera distance, despawn
    move.l RAM_CAMERA_CURRENT, a1
    move.w Entity_PosX(a0), d0
    move.w Camera_PosX(a1), d1
    sub.w  d1, d0
    ABS.W  d0
    cmp.w  #EPROJECTILE_DESPAWN_DIST_X, d0
    bge    @Despawn
    move.w Entity_PosY(a0), d0
    move.w Camera_PosY(a1), d1
    sub.w  d1, d0
    ABS.W  d0
    cmp.w  #EPROJECTILE_DESPAWN_DIST_Y, d0
    bge    @Despawn

    rts
    
    @Despawn:

    bsr    ENT_DespawnEntity
    
    rts