; ============================================================================================
; LUMINARY - a game engine and framework for the SEGA Mega Drive
; ============================================================================================
; Matt Phillips - Big Evil Corporation Ltd - 1st January 2027
; ============================================================================================
; NEWTRON_B.ASM - Blue Newtron
; ============================================================================================

; Newtron constants

; Newtron spawn data
    ENTITY_SPAWN_DATA_BEGIN ENewtronB
    ENTITY_SPAWN_DATA_END

; Newtron entity
    ENTITY_BEGIN ENewtronB
    ENT_COMPONENT ECSprite
    ENT_COMPONENT ECEnemy
    ENTITY_END

ENewtronB_Initialise:
    ; ======================================
    ; ENewtronB constructor
    ; ======================================
	; a0   Entity
    ; a1   Entity spawn data
    ; ======================================

    rts

ENewtronB_Shutdown:
    rts

ENewtronB_Update:
    ; ======================================
    ; ENewtronB movement path update
    ; ======================================
	; a0   Entity
    ; ======================================

    rts
