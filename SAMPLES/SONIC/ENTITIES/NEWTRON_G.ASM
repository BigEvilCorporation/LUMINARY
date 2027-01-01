; ============================================================================================
; LUMINARY - a game engine and framework for the SEGA Mega Drive
; ============================================================================================
; Matt Phillips - Big Evil Corporation Ltd - 1st January 2027
; ============================================================================================
; NEWTRON_G.ASM - Green Newtron
; ============================================================================================

; Newtron constants
ENEWTRON_G_ACTIVATION_DISTANCE_X  equ 0x0080
ENEWTRON_G_ACTIVATION_DISTANCE_Y  equ 0x0010
ENEWTRON_G_ATTACK_ANIM_FRAME      equ 1
ENEWTRON_G_PROJECTILE_OFFSET_X    equ -0x0010
ENEWTRON_G_PROJECTILE_OFFSET_Y    equ -0x0008
ENEWTRON_G_PROJECTILE_VEL_X       equ -0x00020000

ENEWTRON_G_STATE_HIDDEN           equ 0
ENEWTRON_G_STATE_FADE_IN          equ 1
ENEWTRON_G_STATE_ATTACK           equ 2
ENEWTRON_G_STATE_FADE_OUT         equ 3

; Newtron projectile type
	PROJECTILE_DEFINE NewtronG,actor_newtron_spritesheet_projectile,actor_newtron_sheet_projectile_anim_projectile,1

; Newtron spawn data
    ENTITY_SPAWN_DATA_BEGIN ENewtronG
    ENTITY_SPAWN_DATA_END

; Newtron entity
    ENTITY_BEGIN ENewtronG
ENewtronG_State                 rs.b 1
ENewtronG_Attacked              rs.b 1
    ENT_COMPONENT ECSprite
    ENT_COMPONENT ECEnemy
    ENTITY_END

ENewtronG_Initialise:
    ; ======================================
    ; ENewtronG constructor
    ; ======================================
	; a0   Entity
    ; a1   Entity spawn data
    ; ======================================

    ; Hide until activated
    move.b #ENEWTRON_G_STATE_HIDDEN, ENewtronG_State(a0)
    ENT_GETCOMPONENT ENewtronG,ECSprite,a0,a1
    bclr   #ECSPRITE_STATE_FLAG_VISIBLE, ECSprite_StateFlags(a1)

    rts

ENewtronG_Shutdown:
    rts

ENewtronG_Update:
    ; ======================================
    ; ENewtronG movement path update
    ; ======================================
	; a0   Entity
    ; ======================================

    move.b ENewtronG_State(a0), d0
    cmp.b  #ENEWTRON_G_STATE_HIDDEN, d0
    beq    @StateHidden
    cmp.b  #ENEWTRON_G_STATE_FADE_IN, d0
    beq    @StateFadeIn
    cmp.b  #ENEWTRON_G_STATE_ATTACK, d0
    beq    @StateAttack
    cmp.b  #ENEWTRON_G_STATE_FADE_OUT, d0
    beq    @StateFadeOut

    ; ======================================
    ; ENEWTRON_G_STATE_HIDDEN
    ; ======================================
    @StateHidden:

    ; Check if player is within activation distance
    move.l RAM_PLAYER_1, a1
    move.w Entity_PosX(a0), d0
    move.w Entity_PosX(a1), d1
    sub.w  d1, d0
    ABS.w  d0
    cmp.w  #ENEWTRON_G_ACTIVATION_DISTANCE_X, d0
    bgt    @OutOfDistance

    move.w Entity_PosY(a0), d0
    move.w Entity_PosY(a1), d1
    sub.w  d1, d0
    ABS.w  d0
    cmp.w  #ENEWTRON_G_ACTIVATION_DISTANCE_Y, d0
    bgt    @OutOfDistance

    ; Fade in
    PUSH.L a0
    ENT_GETCOMPONENT ENewtronG,ECSprite,a0,a0
    lea    actor_newtron_spritesheet_green, a1
    lea    actor_newtron_sheet_green_anim_fade_in, a2
    bsr    ECSprite_LoadAnimation
    bset   #ECSPRITE_STATE_FLAG_VISIBLE, ECSprite_StateFlags(a0)
    bclr   #ECSPRITE_STATE_FLAG_LOOPING, ECSprite_StateFlags(a0)
    POP.L  a0

    move.b #ENEWTRON_G_STATE_FADE_IN, ENewtronG_State(a0)

    @OutOfDistance:

    rts

    ; ======================================
    ; ENEWTRON_G_STATE_FADE_IN
    ; ======================================
    @StateFadeIn:

    ; Wait for animation to finish
    ENT_GETCOMPONENT ENewtronG,ECSprite,a0,a1
    btst   #ECSPRITE_STATE_FLAG_PLAYING, ECSprite_StateFlags(a1)
    bne    @FadingIn

    ; Begin attack
    PUSH.L a0
    ENT_GETCOMPONENT ENewtronG,ECSprite,a0,a0
    lea    actor_newtron_spritesheet_green, a1
    lea    actor_newtron_sheet_green_anim_attack, a2
    bsr    ECSprite_LoadAnimation
    bclr   #ECSPRITE_STATE_FLAG_LOOPING, ECSprite_StateFlags(a0)
    POP.L  a0

    move.b #ENEWTRON_G_STATE_ATTACK, ENewtronG_State(a0)
    move.b #0x0, ENewtronG_Attacked(a0)

    @FadingIn:

    rts

    ; ======================================
    ; ENEWTRON_G_STATE_ATTACK
    ; ======================================
    @StateAttack:

    ; Spawn projectile on attack frame
    tst.b  ENewtronG_Attacked(a0)
    bne    @ProjectileFired

    ENT_GETCOMPONENT ENewtronG,ECSprite,a0,a1
    move.l ECSprite_AnimSubFrame(a1), d0
    swap   d0   ; Subframes to frames
    cmp.b  #ENEWTRON_G_ATTACK_ANIM_FRAME, d0
    bne    @Attacking

    move.w  Entity_PosX(a0), d0
    move.w  Entity_PosY(a0), d1

    move.w #ENEWTRON_G_PROJECTILE_OFFSET_X, d3   ; X spawn offset and X velocity to match flipping
    move.l #ENEWTRON_G_PROJECTILE_VEL_X, d4
    btst   #VDP_SPRITE_FLAG_FLIPX-8, ECSprite_DrawFlags(a1)
    beq    @NoFlip
    neg.w  d3
    neg.l  d4
    @NoFlip:
    add.w  d3, d0
    addi.w #ENEWTRON_G_PROJECTILE_OFFSET_Y, d1

    PROJECTILE_SPAWN NewtronG,d0,d1,d4,#0x0,#0x0,#0x0,a2

    move.b #0x1, ENewtronG_Attacked(a0)

    @ProjectileFired:

    ; If animation finished, begin fading out
    ENT_GETCOMPONENT ENewtronG,ECSprite,a0,a1
    btst   #ECSPRITE_STATE_FLAG_PLAYING, ECSprite_StateFlags(a1)
    bne    @Attacking

    PUSH.L a0
    ENT_GETCOMPONENT ENewtronG,ECSprite,a0,a0
    lea    actor_newtron_spritesheet_green, a1
    lea    actor_newtron_sheet_green_anim_fade_out, a2
    bsr    ECSprite_LoadAnimation
    bclr   #ECSPRITE_STATE_FLAG_LOOPING, ECSprite_StateFlags(a0)
    POP.L  a0

    move.b #ENEWTRON_G_STATE_FADE_OUT, ENewtronG_State(a0)

    @Attacking:

    rts

    ; ======================================
    ; ENEWTRON_G_STATE_FADE_OUT
    ; ======================================
    @StateFadeOut:

    ; If animation finished, delete
    ENT_GETCOMPONENT ENewtronG,ECSprite,a0,a1
    btst   #ECSPRITE_STATE_FLAG_PLAYING, ECSprite_StateFlags(a1)
    bne    @FadingOut

    bsr    ENT_DespawnEntity

    @FadingOut:

    rts
