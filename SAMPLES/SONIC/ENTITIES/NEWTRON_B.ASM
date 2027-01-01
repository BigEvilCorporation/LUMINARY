; ============================================================================================
; LUMINARY - a game engine and framework for the SEGA Mega Drive
; ============================================================================================
; Matt Phillips - Big Evil Corporation Ltd - 1st January 2027
; ============================================================================================
; NEWTRON_B.ASM - Blue Newtron
; ============================================================================================

; Newtron constants
ENEWTRON_B_HEIGHT                 equ 0x0008
ENEWTRON_B_ACTIVATION_DISTANCE_X  equ 0x0080
ENEWTRON_B_ACTIVATION_DISTANCE_Y  equ 0x0040
ENEWTRON_B_DROP_ANIM_FRAME        equ 3
ENEWTRON_B_THRUSTER_OFFSET_X      equ 28
ENEWTRON_B_THRUSTER_OFFSET_Y      equ -10
ENEWTRON_B_VEL_X                  equ -0x00020000
ENEWTRON_B_DESPAWN_DIST_X         equ VDP_SCREEN_WIDTH_PX*2
ENEWTRON_B_DESPAWN_DIST_Y         equ VDP_SCREEN_HEIGHT_PX*2

ENEWTRON_B_STATE_HIDDEN           equ 0
ENEWTRON_B_STATE_FADE_IN          equ 1
ENEWTRON_B_STATE_DROPPING         equ 2
ENEWTRON_B_STATE_MOVING           equ 3

; Newtron spawn data
    ENTITY_SPAWN_DATA_BEGIN ENewtronB
    ENTITY_SPAWN_DATA_END

; Newtron entity
    ENTITY_BEGIN ENewtronB
ENewtronB_State                 rs.b 1
    ENT_COMPONENT_NAMED ECSprite,SpriteBody
    ENT_COMPONENT_NAMED ECSprite,SpriteThruster
    ENT_COMPONENT ECPhysBodyBasic
    ENT_COMPONENT ECEnemy
    ENTITY_END

ENewtronB_Initialise:
    ; ======================================
    ; ENewtronB constructor
    ; ======================================
	; a0   Entity
    ; a1   Entity spawn data
    ; ======================================
    
    ; Override height so physics body stays flush with ground
    move.w #ENEWTRON_B_HEIGHT/2, Entity_ExtentsY(a0)

    ; Hide and stay still until activated
    move.b #ENEWTRON_B_STATE_HIDDEN, ENewtronB_State(a0)
    ENT_GETCOMPONENT ENewtronB,SpriteBody,a0,a1
    ENT_GETCOMPONENT ENewtronB,SpriteThruster,a0,a2
    ENT_GETCOMPONENT ENewtronB,ECPhysBodyBasic,a0,a3
    bclr   #ECSPRITE_STATE_FLAG_VISIBLE, ECSprite_StateFlags(a1)
    bclr   #ECSPRITE_STATE_FLAG_VISIBLE, ECSprite_StateFlags(a2)
    bclr   #ECPHYSBODY_FLAG_BIT_GRAVITY, ECPhysBodyBasic_Flags(a3)

    ; Offset thruster
    move.b #ENEWTRON_B_THRUSTER_OFFSET_X, ECSprite_PosX(a2)
    move.b #ENEWTRON_B_THRUSTER_OFFSET_Y, ECSprite_PosY(a2)

    ; Don't collide with walls
    bclr   #ECPHYSBODY_FLAG_BIT_COL_WALL, ECPhysBodyBasic_Flags(a3)

    rts

ENewtronB_Shutdown:
    rts

ENewtronB_Update:
    ; ======================================
    ; ENewtronB movement path update
    ; ======================================
	; a0   Entity
    ; ======================================

    move.b ENewtronB_State(a0), d0
    cmp.b  #ENEWTRON_B_STATE_HIDDEN, d0
    beq    @StateHidden
    cmp.b  #ENEWTRON_B_STATE_FADE_IN, d0
    beq    @StateFadeIn
    cmp.b  #ENEWTRON_B_STATE_DROPPING, d0
    beq    @StateDropping
    cmp.b  #ENEWTRON_B_STATE_MOVING, d0
    beq    @StateMoving

    ; ======================================
    ; ENEWTRON_B_STATE_HIDDEN
    ; ======================================
    @StateHidden:

    ; Check if player is within activation distance
    move.l RAM_PLAYER_1, a1
    move.w Entity_PosX(a0), d0
    move.w Entity_PosX(a1), d1
    sub.w  d1, d0
    ABS.w  d0
    cmp.w  #ENEWTRON_B_ACTIVATION_DISTANCE_X, d0
    bgt    @OutOfDistance

    move.w Entity_PosY(a0), d0
    move.w Entity_PosY(a1), d1
    sub.w  d1, d0
    ABS.w  d0
    cmp.w  #ENEWTRON_B_ACTIVATION_DISTANCE_Y, d0
    bgt    @OutOfDistance

    ; Fade in
    PUSH.L a0
    ENT_GETCOMPONENT ENewtronB,SpriteBody,a0,a0
    lea    actor_newtron_spritesheet_blue, a1
    lea    actor_newtron_sheet_blue_anim_fade_in, a2
    bsr    ECSprite_LoadAnimation
    bset   #ECSPRITE_STATE_FLAG_VISIBLE, ECSprite_StateFlags(a0)
    bclr   #ECSPRITE_STATE_FLAG_LOOPING, ECSprite_StateFlags(a0)
    POP.L  a0

    move.b #ENEWTRON_B_STATE_FADE_IN, ENewtronB_State(a0)

    @OutOfDistance:

    rts

    ; ======================================
    ; ENEWTRON_B_STATE_FADE_IN
    ; ======================================
    @StateFadeIn:

    ENT_GETCOMPONENT ENewtronB,SpriteBody,a0,a1
    move.l ECSprite_AnimSubFrame(a1), d0
    swap   d0   ; Subframes to frames
    cmp.b  #ENEWTRON_B_DROP_ANIM_FRAME, d0
    bne    @FadingIn

    ; Enable gravity
    ENT_GETCOMPONENT ENewtronB,ECPhysBodyBasic,a0,a1
    bset   #ECPHYSBODY_FLAG_BIT_GRAVITY, ECPhysBodyBasic_Flags(a1)

    move.b #ENEWTRON_B_STATE_DROPPING, ENewtronB_State(a0)

	@FadingIn:
	
    rts

    ; ======================================
    ; ENEWTRON_B_STATE_DROPPING
    ; ======================================
    @StateDropping:

    ; Wait until dropped to the floor
    ENT_GETCOMPONENT ENewtronB,ECPhysBodyBasic,a0,a1
    btst   #COLLISION_FLAG_BIT_TERRAIN_B, ECPhysBodyBasic_LastTerrainFlags(a1)
    beq    @InAir

    ; Start moving
    move.l #ENEWTRON_B_VEL_X, d0
    ENT_GETCOMPONENT ENewtronB,SpriteBody,a0,a2
    btst   #VDP_SPRITE_FLAG_FLIPX-8, ECSprite_DrawFlags(a2)
    beq    @NoFlip
    neg.l  d0
    @NoFlip:
    move.l d0, ECPhysBodyBasic_VelX(a1)

    ; Play move anim
    PUSH.L a0
    ENT_GETCOMPONENT ENewtronB,SpriteBody,a0,a0
    lea    actor_newtron_spritesheet_blue, a1
    lea    actor_newtron_sheet_blue_anim_move, a2
    bsr    ECSprite_LoadAnimation
    POP.L  a0

    ; Enable thruster
    ENT_GETCOMPONENT ENewtronB,SpriteThruster,a0,a1
    bset   #ECSPRITE_STATE_FLAG_VISIBLE, ECSprite_StateFlags(a1)

    move.b #ENEWTRON_B_STATE_MOVING, ENewtronB_State(a0)

    @InAir:

    rts

    ; ======================================
    ; ENEWTRON_B_STATE_MOVING
    ; ======================================
    @StateMoving:

    ; If out of camera distance, despawn
    move.l RAM_CAMERA_CURRENT, a1
    move.w Entity_PosX(a0), d0
    move.w Camera_PosX(a1), d1
    sub.w  d1, d0
    ABS.W  d0
    cmp.w  #ENEWTRON_B_DESPAWN_DIST_X, d0
    bge    @Despawn
    move.w Entity_PosY(a0), d0
    move.w Camera_PosY(a1), d1
    sub.w  d1, d0
    ABS.W  d0
    cmp.w  #ENEWTRON_B_DESPAWN_DIST_Y, d0
    bge    @Despawn

    rts
    
    @Despawn:

    bsr    ENT_DespawnEntity

    rts
