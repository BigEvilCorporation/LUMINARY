; ============================================================================================
; LUMINARY - a game engine and framework for the SEGA Mega Drive
; ============================================================================================
; Matt Phillips - Big Evil Corporation Ltd - 31st December 2026
; ============================================================================================
; CRABMEAT.ASM - Sonic 1 angry crab
; ============================================================================================

; Crabmeat constants
ECRABMEAT_STATE_WALK                     equ 0
ECRABMEAT_STATE_ATTACK                   equ 1
ECRABMEAT_STATE_RESET                    equ 2

ECRABMEAT_VEL_X                          equ 0x00008000
ECRABMEAT_WAIT_TIME                      equ 60*1

ECRABMEAT_PROJECTILE_VELX                equ 0x00006000
ECRABMEAT_PROJECTILE_IMPULSE_Y           equ 0x00028000
ECRABMEAT_PROJECTILE_GRAVITY             equ 0x00001800
ECRABMEAT_PROJECTILE_OFFSETX             equ 0x0010
ECRABMEAT_PROJECTILE_OFFSETY             equ 0x0008

	PROJECTILE_DEFINE Crabmeat,actor_crabmeat_spritesheet_projectile,actor_crabmeat_sheet_projectile_anim_projectile,0

; Crabmeat spawn data
    ENTITY_SPAWN_DATA_BEGIN ECrabmeat
    ENTITY_SPAWN_DATA_END

; Crabmeat entity
    ENTITY_BEGIN ECrabmeat
ECrabmeat_VelX                           rs.l 1
ECrabmeat_StartPosX                      rs.w 1
ECrabmeat_Timer                          rs.w 1
ECrabmeat_State                          rs.b 1
    ENT_COMPONENT ECSprite
    ENT_COMPONENT ECEnemy
    ENTITY_END

ECrabmeat_Initialise:
    ; ======================================
    ; ECrabmeat constructor
    ; ======================================
	; a0   Entity
    ; a1   Entity spawn data
    ; ======================================

    ; Initial state
    move.w Entity_PosX(a0), ECrabmeat_StartPosX(a0)
    move.l #-ECRABMEAT_VEL_X, ECrabmeat_VelX(a0)
    move.b #ECRABMEAT_STATE_WALK, ECrabmeat_State(a0)

    ; Aim left
    move.b #0x1, d0
    ENT_GETCOMPONENT ECrabmeat,ECSprite,a0,a0
    SPRITE_COMPONENT_SETFLIPX_REG a0,d0

    ; Initial animation
    PUSH.L a0
    ENT_GETCOMPONENT ECrabmeat,ECSprite,a0,a0
    lea    actor_crabmeat_spritesheet_walk, a1
    lea    actor_crabmeat_sheet_walk_anim_walk, a2
    bsr    ECSprite_LoadAnimation
    POP.L  a0

    rts

ECrabmeat_Shutdown:
    rts

ECrabmeat_Update:
    ; ======================================
    ; ECrabmeat update
    ; ======================================
	; a0   Entity
    ; ======================================

    move.b ECrabmeat_State(a0), d0
    cmp.b  #ECRABMEAT_STATE_WALK, d0
    beq    @StateWalk
    cmp.b  #ECRABMEAT_STATE_ATTACK, d0
    beq    @StateAttack
    cmp.b  #ECRABMEAT_STATE_RESET, d0
    beq    @StateReset

    ; ======================================
	; ECRABMEAT_STATE_WALK
    ; ======================================
    @StateWalk:

    ; Move
    move.l ECrabmeat_VelX(a0), d0
    move.l Entity_PosX(a0), d1
    add.l  d0, d1

    ; Moved back to original pos?
    move.l ECrabmeat_StartPosX(a0), d2
    cmp.l  d2, d1
    blt    @CheckTerrain
    bra    @StartAttack

    @CheckTerrain:

    ; Found edge of terrain?
    PUSHM.L d1/a0
    move.l a0, a3
    move.l RAM_SCENE_DATA, a4
    move.l SceneData_ColMap(a4), a0
    move.l SceneData_ColStampset(a4), a1
    move.l SceneData_ColTileset(a4), a2
    move.w SceneData_ColMapWidthStamps(a4), d2

    move.w Entity_ExtentsX(a3), d3  ; Probe offset to edge of sprite
    lsr.w  #0x1, d3
    ENT_GETCOMPONENT ECrabmeat,ECSprite,a3,a5
    btst   #VDP_SPRITE_FLAG_FLIPX-8, ECSprite_DrawFlags(a5)
    beq    @NoFlip
    neg.w  d3
    @NoFlip:
    
    move.w #0x0, d4
    bsr    PHYS_EntityFindFloor
    POPM.L d1/a0
    btst   #COLLISION_FLAG_BIT_TERRAIN_W, d3
    bne    @Moving

    ; Stop and wait to attack
    @StartAttack:
    move.b #ECRABMEAT_STATE_ATTACK, ECrabmeat_State(a0)
    move.w #ECRABMEAT_WAIT_TIME, ECrabmeat_Timer(a0)

    ; Set idle anim
    PUSH.L a0
    ENT_GETCOMPONENT ECrabmeat,ECSprite,a0,a0
    lea    actor_crabmeat_spritesheet_idle, a1
    move.l #0x0, a2
    bsr    ECSprite_LoadAnimation
    POP.L  a0

    ; Apply new position
    @Moving:
    move.l d1, Entity_PosX(a0)

    rts

    ; ======================================
	; ECRABMEAT_STATE_ATTACK
    ; ======================================
    @StateAttack:

    ; Timer elapsed?
    move.w Ecrabmeat_Timer(a0), d0
    tst.w  d0
    beq    @AttackTimer
    subi.w #0x1, d0
    move.w d0, Ecrabmeat_Timer(a0)
    beq    @AttackTimerElapsed

    @AttackTimer:
    rts

    @AttackTimerElapsed:

    ; Set attack anim
    PUSH.L a0
    ENT_GETCOMPONENT ECrabmeat,ECSprite,a0,a0
    lea    actor_crabmeat_spritesheet_attack, a1
    move.l #0x0, a2
    bsr    ECSprite_LoadAnimation
    POP.L  a0

    ; Fire projectiles
    move.w #ECRABMEAT_PROJECTILE_OFFSETX, d0
    move.w #-ECRABMEAT_PROJECTILE_OFFSETY, d1
    bsr    ECrabMeat_SpawnProjectile

    move.w #-ECRABMEAT_PROJECTILE_OFFSETX, d0
    move.w #-ECRABMEAT_PROJECTILE_OFFSETY, d1
    bsr    ECrabMeat_SpawnProjectile

    ; Wait to reset
    move.b #ECRABMEAT_STATE_RESET, ECrabmeat_State(a0)
    move.w #ECRABMEAT_WAIT_TIME, ECrabmeat_Timer(a0)

    rts

    ; ======================================
	; ECRABMEAT_STATE_RESET
    ; ======================================
    @StateReset:

    ; Timer elapsed?
    move.w Ecrabmeat_Timer(a0), d0
    tst.w  d0
    beq    @ResetTimer
    subi.w #0x1, d0
    move.w d0, Ecrabmeat_Timer(a0)
    beq    @ResetTimerElapsed

    @ResetTimer:
    rts

    @ResetTimerElapsed:

    ; Switch direction
    neg.l  ECrabmeat_VelX(a0)
    ENT_GETCOMPONENT ECrabmeat,ECSprite,a0,a1
    SPRITE_COMPONENT_FLIPX a1

    ; Back to walk state
    move.b #ECRABMEAT_STATE_WALK, ECrabmeat_State(a0)

    ; Start walk anim
    PUSH.L a0
    ENT_GETCOMPONENT ECrabmeat,ECSprite,a0,a0
    lea    actor_crabmeat_spritesheet_walk, a1
    lea    actor_crabmeat_sheet_walk_anim_walk, a2
    bsr    ECSprite_LoadAnimation
    POP.L  a0

    rts

ECrabMeat_SpawnProjectile:
    ; ======================================
    ; ECrabmeat projectile spawner
    ; ======================================
	; a0   Entity
    ; d0.w Offset X
    ; d1.w Offset Y
    ; ======================================

    PUSH.W d0
    add.w  Entity_PosX(a0), d0
    add.w  Entity_PosY(a0), d1
    PROJECTILE_SPAWN Crabmeat,d0,d1,#ECRABMEAT_PROJECTILE_VELX,#-ECRABMEAT_PROJECTILE_IMPULSE_Y,#0x0,#ECRABMEAT_PROJECTILE_GRAVITY,a2
    POP.W  d0
    
    ; Reverse velocity if facing left
    tst.w  d0
    bge    @FaceRight
    neg.l  EProjectile_VelX(a2)
    @FaceRight:

    rts
