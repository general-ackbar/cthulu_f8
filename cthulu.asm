; Assemble instruction % dasm sprite.asm  -f3 -ogame.bin

	processor f8
	include	"inc/ves.h"	

game_size		=	2			; game size in kilobytes

background:		equ	 10


; BZ: A = value
; BNZ: A != value
; BM: A < value
; BP: A >= value
; BC: A < value (unsigned)
; BNC: A >= value (unsigned)

;---------------------------------------------------------------------------
; Cartridge Initalization unsing macros from ves.h
;---------------------------------------------------------------------------
	org	$800

LEFT = $01
RIGHT = $02
INACTIVE = $0
RUBY = $01
MONSTER = $02


cartridge.init:
	; initalize the system
	CARTRIDGE_START
	CARTRIDGE_INIT

	
;---------------------------------------------------------------------------
; Main Program 
;---------------------------------------------------------------------------


	
;-------------------------------------
; Clear screen and set background
;-------------------------------------
;	li	$d6		; clear screen to gray
;	li	$c0		; clear screen to green
;	li	$21		; clear screen to b/w
	li	$93		; clear screen to blue
	lr	3, A
	pi	BIOS_CLEAR_SCREEN
	

;	jmp start
intro.screen.display:	
	dci	gfx.intro.parameters	; address of parameters
	pi	MultiBlitGfx

intro.wait:
	pi readController
	ni %11000000			;Await up or down press
	bnz start
	jmp intro.wait
	
	
	;20: player X
	;21: player y
	;22: score
	;23: chtulu direction 
	;24: chtulu x
	;25: chtulu y
	;30: drop active
	;31: drop x
	;32: drop y
	
	
restart:
	li	$d6		
	lr	3, A
	pi	BIOS_CLEAR_SCREEN
	
start:

	dci gfx.background.parameters
	pi blitGraphic	

	;20 = X, 21=Y	
	lisu 2          ; upper nibble = 2  -> 0x20..0x2F
    lisl 0          ; lower nibble = 0  -> 0x20
    li 50      		; X-position
    lr i,a        	; [ISAR] = A , ISAR++
    li 48			; Y-Position
    lr i,a
    
;    li 0			; score = 0
;    lr i, a
	pi score.init
    
    ;23 = Direction, 24=X, 25=Y 
    lisu 2
    lisl 3
    li LEFT	
    lr i,a			;store direction
    li 50
    lr i,a			;store X
    li 10
    lr i,a			;store Y
    
    ;26=type, 27=x, 28=Y
    lisu 3
    lisl 0
    li 0
    lr i, a

    pi score.draw

main:
	pi readController
	ni %00001111
	lr 8, A
	
	lr A, 8
	ni %00000001
	bnz player.move.right

	lr A, 8
	ni %00000010
	bnz player.move.left


main.update.player:
	jmp draw.player
main.update.chtulu:
	jmp chtulu.move
main.update.drop
	jmp drop.move
main.done:
	jmp main


game.over.won:
	li	$93		; clear screen to b/w
	lr	3, A
	pi	BIOS_CLEAR_SCREEN	
	
	dci	gfx.won.parameters	; address of parameters
	pi	MultiBlitGfx
	jmp game.over.wait

game.over.lost:
	li	$21		; clear screen to b/w
	lr	3, A
	pi	BIOS_CLEAR_SCREEN	
	
	dci	gfx.death.parameters	; address of parameters
	pi	MultiBlitGfx

game.over.wait:
	pi readController
	ni %11000000
	bnz restart
	jmp game.over.wait



;----------------------------------------------------
; MOVE 
;----------------------------------------------------

player.move.right:
	lisu 2
    lisl 0         
    li 0
    lr 9,a 
	pi clear.sprite.horizontal
	lisu 2
    lisl 0          ; X

    lr  a,i        ; A = X
    ai 	$1          ; X++
    ci	94						; if A < 93 move right
    bc player.move.right.continue
    ai	$ff
player.move.right.continue:   
    lisu 2
    lisl 0
    lr   i,a
	jmp draw.player

player.move.left:
	lisu 2
    lisl 0          
    li 7
    lr 9,a  
	pi clear.sprite.horizontal
	lisu 2
    lisl 0          ; X

    lr   a,i        ; A = X
    ai   $FF          ; X--
    ci	1
    bnc player.move.left.continue
    ai	$1
player.move.left.continue:   
    lisu 2
    lisl 0
    lr   i,a        
	jmp draw.player


drop.move:
	lisu 3
	lisl 0
	lr a, i
	ci INACTIVE
	bz drop.move.done
	lisl 3
	lisl 1
	li 0
	lr 9, a
	pi clear.sprite.vertical
	lisl 3	
	lisl 1
	lr a, i			;x
	lr 9, a
	lr a, i			;y
	ai 1
	lr 10, a
	lisu 2
	lisl 0
	pi check.collision
	ci 1
	bz drop.move.caught
	lr a, 10
	lisu 3
	lisl 2	
	
	ci 52
	bm drop.move.lost	
	lisl 2
	lr i, a	
drop.move.done:
	jmp draw.drop
drop.move.lost:
	lisu 3
	lisl 0
	lr a, i
	ci MONSTER				;Check if lost drop is a monster
	bz drop.move.stop		;Drop was a monster, so just continue
	
	lisu 2					;check is score is zero
	lisl 2
	lr a, i
	ci $0					; if so -> game over
	bz game.end.lost
	
	li $ff
	lr 8, a
	pi score.update
	jmp drop.move.stop
drop.move.caught:
	lisu 3
	lisl 0
	lr a, i
	ci MONSTER
	bz game.end.lost

	li $1
	lr 8, a
	pi score.update
drop.move.stop
	lisu 3
	lisl 0
	li 0
	lr i, a
	lisl 1
	pi clear.sprite
	pi check.game.won
	ci 1
	bz game.end.won
	pi score.draw
	jmp draw.drop

game.end.won:
	jmp game.over.won
	
game.end.lost:
	jmp game.over.lost


chtulu.move:
	lisu 2
    lisl 3           
	lr a, i					; direction -> a
	ci LEFT
	bnz chtulu.move.right
		
chtulu.move.left:
	lisu 2
    lisl 4          
    li 12
    lr 9,a  
	pi clear.sprite.horizontal
	lisu 2
    lisl 4
    
	lr 	a, i
    ai	$ff
    ci 2
    bm chtulu.move.continue
    lisu 2
    lisl 3
    li RIGHT
    lr i,a
    li 2
	br chtulu.move.continue
	
chtulu.move.right:
	lisu 2
    lisl 4         
    li 0
    lr 9,a  
	pi clear.sprite.horizontal
	lisu 2
    lisl 4
    
    lr  a,i         		; A = X    
    ai  $1          		; X++
    ci  89					; Compare X to 89
    bp  chtulu.move.continue	; If lower than 89 branch to continue

    lisu 2
    lisl 3  
    li LEFT					; if higher than 90 load $02
    lr i,a 				; Store new direction in 0x23
	li 89
	    
chtulu.move.continue:   
    lisu 2
    lisl 4					;load chtulu's X
    lr   i,a				;store A (current X) in 0x24

    lr	 1, a				; move X to r1
    lisl 0					;load player X
    lr 	 a, i
    as   1					;add player X to chtulu X

    lr 1, a					; transfer a to r1
    pi LFSR
    lr a, 1

    ci 55
    bp chtulu.drop
	jmp draw.chtulu
chtulu.drop:
	jmp spawn.drop

	
;----------------------------------------------------
; DRAW 
;----------------------------------------------------

	
draw.player:
	lisu 2
    lisl 0    
	lr A, i
	lr 1, a

	lr A, i
	lr 2, a
	
	li 8
	lr 3, A
	lr 4, A
	dci gfx.sprite.player
	pi multiblit
	jmp main.update.chtulu

draw.chtulu:
	lisu 2
    lisl 4 
	lr a, i
	lr 1, a

	lr a, i
	lr 2, a
	
	li 13
	lr 3, A
	li 8
	lr 4, A
	dci gfx.sprite.cthulu.small
	pi multiblit
	jmp main.update.drop

draw.drop:
	lisu 3
    lisl 0
    lr a, i
    ci 0
    bz draw.drop.done
    ci 1
	bz draw.drop.ruby
draw.drop.monster:
	dci gfx.sprite.monster	
	jmp draw.drop.sprite
draw.drop.ruby:
	dci gfx.sprite.ruby	
draw.drop.sprite:
	lr a, i
	lr 1, a

	lr a, i
	lr 2, a
	
	li 6
	lr 3, A
	lr 4, A
	pi multiblit
draw.drop.done:
	jmp main.done



;------------------------
; Check Win condition
;------------------------
check.game.won
	lisu 2
	lisl 2
	lr a, i
	ci $99
	bz check.game.yes
	li 0
	br check.game.done
check.game.yes:
	li 1
check.game.done:		
    pop

;------------------------
; Spawns a drop at chtulu x and fixed y
;------------------------
spawn.drop:	
	lisu 3
	lisl 0
	lr a, i
	ci 0
	bnz spawn.drop.end

	lisu 2
	lisl 4	
	lr a , i
	lr 8, a
	
	lisl 0			;Hardly random, but decide the type of drop based on player's X
	ni %0000001
	ai 1			
;	li 1
	lisu 3
	lisl 0
	lr i, a
	lr a, 8
	lr i, a
	li 18		;y
	lr i,a
spawn.drop.end:
	jmp draw.chtulu

;------------------------
; Expects ISAR address to point to sprite
; and R9 is set to offset 0 (left side) or 7 (right side)
;------------------------	
clear.sprite.horizontal:
	lr k, p
;	li COLOR_BACKGROUND
	li COLOR_BLUE
	lr 1, a
	lr a,i		;X
	as 9
	lr 3,a
	lr a,i		;Y
	lr 4,a
	li 1		
	lr 5, a		;W
	li 8
	lr 6, a		;H
	dci gfx.sprite.blank
	pi blit	
	pk
	pop

;------------------------
; Expects ISAR address to point to sprite
; and R9 is set to offset 0 (left side) or 7 (right side)
;------------------------	
clear.sprite.vertical:
	lr k, p
;	li COLOR_BACKGROUND
	li COLOR_BLUE
	lr 1, a
	lr a,i		;X
	lr 3,a
	lr a,i		;Y
	as 9
	lr 4,a
	li 8		
	lr 5, a		;W
	li 1
	lr 6, a		;H
	dci gfx.sprite.blank
	pi blit	
	pk
	pop
	
;------------------------
; Expects ISAR address to point to sprite
;------------------------	
clear.sprite:
	lr k, p
;	li COLOR_BACKGROUND
	li COLOR_BLUE	
	lr 1, a
	lr a,i		;X
	lr 3,a
	lr a,i		;Y
	lr 4,a
	li 8		
	lr 5, a		;W
	lr 6, a		;H
	dci gfx.sprite.blank
	pi blit	
	pk
	pop

	

;------------------------------------
; Enables both controller but reads dato fra RIGHT controller into A
;------------------------------------
readController:
    clr         ; A = 0
    outs 0      ; enable input fra begge controllere
    outs 1      ; clear latch til højre controller-port
    ins  1      ; læs data fra højre controller ind i A
    com         ; inverter bittene: 1 = aktiv, 0 = inaktiv
    pop         ; retur fra PI


;------------------------------------
; Short delay
;------------------------------------
loop.delay:
	lr	k, p
	li	$20
	lr	5, A
	pi	BIOS_DELAY 
	pk
	pop




;----------------------------------------------
; Simple AABB collision for 8x8 sprites
; ISAR -> sprite1, r9/r10 = sprite2 X/Y
; Output: A=1 if collision, A=0 if not 
;----------------------------------------------

check.collision:
    ; X check
    lr k,p
    lr a,i          ; sprite1.X
    lr 5,a		
    lr a,9          ; sprite2.X
	
	com				
	inc
	as 5			
	
    bc check.collision.continue
    com             
    inc

    
check.collision.continue:
    ci 6            ; Compare med 6
    bnc check.collision.none

    
    ; Y check  
    lr a,i          ; sprite1.Y    
    lr 5,a
    lr a,10         ; sprite2.Y

	com 
	inc 
	as 5
	lr a, 5	
	bc check.collision.none

    li 1
    br check.collision.end

check.collision.none:
    li 0       
    
check.collision.end:
    pop


;------------------------------------
; SCORE
;------------------------------------

score.init:
    lisu 2
    lisl 2              ; ISAR = 0x22
    clr
;	li $98
    lr i, a             ; Score = 0
    pop

;Update score with contents of r8
score.update:
	lr a, 8
	ai $66
	
	lisu 2
	lisl 2
	asd i

	lisl 2
	lr i, a
	pop
	
	
score.draw:
	lr k, p
	pi BIOS_PUSH_K 
	lisu 2
	lisl 2
	lr a, i
	lr 9, a
	
	lr a, 9
	sr 4
	ai $80
	lr 0, a
	
	li 48
    lr 1, a
    li 5
    lr 2, a
	pi BIOS_DRAW_CHARACTER
	
	lr a, 9
	ni $0F
	ai $80
	lr 0, a
	
	li 54
    lr 1, a
    li 5
    lr 2, a
	pi BIOS_DRAW_CHARACTER
	
	pi BIOS_POP_K 
	pk
	pop
	

;----------------------------
; Random
;----------------------------

LFSR:             ; Linear Feedback Shift Register
	lr k, p
	clr
	as	1
	bz	doEor
	lr	0, A		; Save original number in r0
	sl	1		; shift one step left
	lr	1, A
	bz	noEor

	; Do XOR if b7 was 1, workaround for missing carry on "sl" 
	lr	A, 0
	ni	%10000000
	bz	noEor
doEor:
	lr	A, 1
	xi	$2b     ; Do the XOR thing
	lr	1, A
noEor:
	pk
	pop
	


print.debug:	
	lr k, p
	pi BIOS_PUSH_K
	lr a, 11
    ai $80
    lr 0, a
    li 10
    lr 1, a
    li 5
    lr 2, a
    pi BIOS_DRAW_CHARACTER
    pi BIOS_POP_K
	pk
	pop
   
;------------------------------------
; Included subroutines
;------------------------------------

	include "inc/drawing.inc"
	include "inc/multiblit.inc"


gfx.intro.parameters:
	.byte	0			; x position
	.byte	0			; y position
	.byte	102			; width
	.byte	58			; height
	.word	gfx.intro.data		; address for the graphics

gfx.death.parameters:
	.byte	0			; x position
	.byte	0			; y position
	.byte	102			; width
	.byte	58			; height
	.word	gfx.death.data		; address for the graphics
	
gfx.won.parameters:
	.byte	0			; x position
	.byte	0			; y position
	.byte	102			; width
	.byte	58			; height
	.word	gfx.won.data		; address for the graphics
	
gfx.background.parameters:
    .byte COLOR_BACKGROUND       ; color 1 (off)
    .byte COLOR_BLUE       ; color 2 (on)
    .byte 0                ; x
    .byte 0                ; y
    .byte 102              ; width  (pixels)
    .byte 58               ; height (pixels)
    .word gfx.background.data    ; bitmap data (1bpp)
	
gfx.background.data:
	REPEAT 102
		.byte $00
	REPEND

	REPEAT 652
		.byte $ff
	REPEND


gfx.sprite.blank:
	.byte $00, $00, $00, $00, $00, $00, $00, $00

gfx.sprite.player:
	.byte	$eb, $ea
	.byte	$8b, $ea
	.byte	$a0, $02
	.byte	$a8, $2b
	.byte	$a8, $2a
	.byte	$a5, $5a
	.byte	$96, $96
	.byte	$5a, $a5



gfx.sprite.cthulu.small:
	.byte	$a8, $00, $0a
	.byte	$a8, $f0, $3c
	.byte	$aa, $1f, $3d
	.byte	$2a, $a0, $00, $2a
	.byte	$80, $22, $00
	.byte	$82, $28, $a2
	.byte	$0a, $88, $88
	.byte	$a2, $8a, $aa, $8a



; width: 6, height: 6
gfx.sprite.ruby:
	.byte	$a5
	.byte	$a9, $d6
	.byte	$75
	.byte	$55, $55
	.byte	$95
	.byte	$6a, $5a


; width: 6, height: 6
gfx.sprite.monster:
	.byte	$8a
	.byte	$22, $a8
	.byte	$10
	.byte	$40, $00
	.byte	$80
	.byte	$28, $a2


gfx.sprite.chtulu.large:
	.byte	$ff, $ff, $ff, $ff
	.byte	$ff, $cf, $f3, $ff
	.byte	$ff, $f3, $cf, $ff
	.byte	$ff, $c0, $03, $f3
	.byte	$ff, $04, $10, $fc
	.byte	$fc, $04, $10, $3c
	.byte	$f0, $00, $00, $03
	.byte	$33, $00, $c3, $3f
	.byte	$33, $0c, $c3, $3f
	.byte	$cf, $cc, $cf, $cf
	.byte	$ff, $3c, $f3, $f0
	.byte	$fc, $ff, $3c, $ff
	.byte	$fc, $ff, $3c, $ff
	.byte	$ff, $3f, $33, $ff
	.byte	$ff, $3c, $f3, $ff
	.byte	$ff, $3c, $fc, $ff





; width: 102, height: 58
; background: $80
gfx.intro.data:
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $80, $0a, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $0a, $aa, $00, $00, $0a, $aa, $0a, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $a8, $02, $aa, $00, $00, $00, $0a, $a8, $02, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $a0, $00, $aa, $80, $00, $00, $00, $2a, $a0, $00, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $80, $28, $8a, $a2, $00, $00, $00, $08, $aa, $22, $80, $2a, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $80, $a8, $20, $a8, $28, $00, $00, $02, $82, $a0, $82, $a0, $2a, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $80, $aa, $08, $8a, $82, $a8, $00, $0a, $a8, $2a, $22, $0a, $a0, $2a, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $a0, $aa, $8a, $88, $2a, $0a, $a8, $02, $aa, $0a, $82, $2a, $2a, $a0, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $a8, $2a, $a2, $a8, $a0, $a8, $b6, $aa, $a9, $e2, $a0, $a2, $a8, $aa, $82, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $2a, $a8, $aa, $8a, $82, $ab, $fa, $aa, $fe, $a8, $2a, $2a, $a2, $aa, $8a, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $8a, $aa, $2a, $a8, $aa, $82, $a3, $aa, $ac, $a8, $2a, $8a, $aa, $8a, $aa, $2a, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $a0, $80, $a2, $00, $a2, $80, $aa, $aa, $a2, $aa, $a0, $2a, $a0, $08, $a0, $20, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $02, $a0, $0a, $82, $82, $a8, $2a, $2a, $8a, $02, $a8, $08, $2a, $00, $a8, $0a, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $a2, $aa, $a2, $aa, $80, $a2, $0a, $88, $02, $2a, $08, $a8, $2a, $a8, $aa, $a8, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $a8, $28, $a2, $a0, $a0, $a0, $a8, $a2, $a2, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $8a, $2a, $2a, $2a, $aa, $8a, $8a, $8a, $2a, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $a8, $20, $a8, $a8, $aa, $a0, $a2, $a0, $82, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $a2, $8a, $aa, $8a, $aa, $2a, $aa, $28, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $ab, $fa, $be, $be, $ba, $ae, $ff, $aa, $fe, $fa, $be, $ba, $ea, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $ba, $ae, $ae, $af, $eb, $bb, $aa, $ae, $ae, $ee, $bb, $fe, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $ab, $ea, $fa, $ea, $ee, $bb, $be, $aa, $fa, $ee, $eb, $ba, $ea, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $ba, $aa, $ee, $af, $eb, $eb, $aa, $ae, $af, $ae, $bb, $ae, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $ab, $fa, $fe, $be, $ee, $ba, $ff, $aa, $ea, $ee, $be, $ba, $ea, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $a5, $56, $95, $55, $95, $69, $59, $56, $96, $55, $aa, $55, $95, $65, $69, $56, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $a5, $55, $59, $55, $56, $56, $95, $a5, $69, $69, $5a, $a5, $6a, $56, $56, $a5, $6a, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $55, $a5, $99, $59, $65, $69, $5a, $56, $96, $95, $aa, $56, $a5, $a5, $6a, $5a, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $95, $aa, $9a, $95, $aa, $56, $95, $a5, $69, $69, $5a, $a5, $6a, $5a, $56, $a5, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $a9, $5a, $aa, $a9, $5a, $a5, $55, $5a, $56, $96, $95, $aa, $55, $55, $a5, $6a, $5a, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $95, $aa, $aa, $95, $aa, $55, $55, $a5, $69, $69, $5a, $a5, $55, $5a, $56, $a5, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $a9, $5a, $aa, $a9, $5a, $a5, $69, $5a, $56, $96, $95, $aa, $56, $a5, $a5, $6a, $5a, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $95, $6a, $9a, $95, $aa, $56, $95, $a5, $69, $69, $5a, $65, $6a, $5a, $55, $95, $6a, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $55, $55, $a9, $5a, $a5, $69, $5a, $55, $56, $95, $56, $56, $a5, $a9, $55, $5a, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $a5, $55, $6a, $55, $69, $56, $95, $69, $55, $a5, $55, $65, $59, $56, $a5, $55, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa
	.byte	$aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa


gfx.death.data:
; sprite 0
; width: 102, height: 58
; background: $80
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $f0, $0f, $c0, $30, $0f, $0c, $30, $f3, $00, $f0, $3f, $03, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $cf, $30, $f3, $cf, $3c, $cf, $c3, $3c, $fc, $3c, $c3, $cf, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $fc, $f3, $c0, $30, $0f, $03, $f0, $c3, $c3, $f0, $3f, $03, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $cf, $30, $f3, $cc, $3c, $cf, $cf, $3c, $fc, $f0, $cf, $0f, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $f0, $0f, $cf, $30, $f0, $cf, $33, $f3, $00, $f0, $3f, $03, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $f0, $0f, $00, $3c, $0f, $c3, $c0, $0c, $fc, $c0, $fc, $0f, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $cf, $3c, $ff, $0f, $33, $cf, $3f, $c3, $3c, $f3, $0f, $3f, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $fc, $f3, $c0, $fc, $0f, $3f, $f0, $3c, $c3, $cf, $3c, $0f, $ff, $3f, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $cf, $3c, $ff, $3c, $33, $cf, $3f, $cf, $3c, $f3, $3c, $3f, $f3, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $fc, $f0, $0f, $00, $3c, $0f, $c0, $c0, $0c, $f3, $00, $fc, $0f, $f0, $c3, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $cf, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $f3, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $c3, $0f, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $3f, $3f, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $cf, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $f3, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $fc, $ff, $ff, $cf, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $f0, $c3, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $fc, $ff, $ff, $ff, $cc, $cc, $ff, $ff, $ff, $ff, $f3, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $fc, $30, $ff, $ff, $00, $00, $33, $ff, $ff, $ff, $ff, $3f, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $fc, $ff, $ff, $00, $00, $00, $cc, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $cf, $ff, $c0, $00, $00, $00, $f3, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $f0, $00, $00, $00, $03, $c3, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $fc, $0f, $c3, $cf, $c0, $0f, $3f, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $c0, $c3, $30, $c3, $00, $f3, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $fc, $0c, $33, $0c, $30, $0f, $cf, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $c0, $fc, $30, $fc, $03, $f3, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $f0, $0c, $c3, $0c, $00, $3f, $cf, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $c0, $cf, $3c, $c0, $03, $f3, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $f0, $00, $00, $00, $00, $3f, $cf, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $0c, $00, $00, $03, $c3, $f3, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $f0, $00, $00, $00, $c0, $ff, $cf, $cf, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $3c, $00, $00, $00, $00, $0c, $f3, $c3, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $fc, $fc, $f0, $00, $00, $00, $00, $ff, $c3, $ff, $cf, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $fc, $f3, $f3, $00, $00, $00, $00, $0f, $cc, $cf, $33, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $f3, $cf, $cc, $f0, $00, $00, $30, $ff, $3f, $cc, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $cf, $33, $cf, $fc, $03, $0c, $0f, $f3, $33, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $cf, $33, $03, $cc, $f3, $fc, $ff, $f3, $3f, $30, $3f, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $fc, $03, $33, $cf, $fc, $cc, $fc, $ff, $c3, $33, $33, $fc, $cf, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $fc, $ff, $3f, $ff, $ff, $ff, $ff, $3c, $cf, $ff, $f3, $cf, $3f, $f3, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $f0, $3f, $ff, $cf, $33, $ff, $ff, $ff, $f3, $3f, $3f, $3c, $f3, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $3f, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $c3, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff

gfx.won.data:
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $fc, $3c, $3f, $0f, $00, $0f, $00, $3f, $ff, $00, $0c, $3c, $3c, $03, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $c3, $c0, $f0, $f0, $00, $c0, $c0, $ff, $f0, $00, $c3, $c3, $c3, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $fc, $3c, $00, $0f, $f0, $fc, $3f, $0f, $ff, $f0, $fc, $00, $3c, $0f, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $c3, $c3, $00, $ff, $0f, $c0, $c0, $ff, $ff, $0f, $c3, $c3, $c3, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $fc, $3c, $3c, $0f, $f0, $ff, $00, $3f, $ff, $f0, $fc, $3c, $3c, $03, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $f0, $00, $3f, $ff, $c0, $3f, $03, $f0, $30, $3f, $f0, $0f, $c0, $00, $f0, $3f, $c0, $c0, $00, $03, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $00, $00, $3f, $f0, $00, $f0, $3f, $03, $03, $ff, $00, $f0, $00, $0f, $03, $fc, $0c, $00, $00, $3f, $ff, $ff
	.byte	$ff, $ff, $ff, $f0, $0f, $00, $ff, $00, $0f, $c0, $c0, $f0, $3f, $f0, $0c, $03, $ff, $f0, $3f, $c0, $ff, $00, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $00, $fc, $03, $c0, $f0, $3c, $00, $3f, $03, $ff, $00, $c0, $ff, $ff, $00, $00, $0f, $f0, $0f, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $f0, $0f, $c0, $3c, $3f, $c3, $f0, $0f, $f0, $3f, $f0, $0c, $0f, $c0, $30, $00, $00, $ff, $00, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $00, $fc, $0f, $00, $00, $0f, $c0, $ff, $03, $ff, $00, $c0, $3f, $03, $03, $fc, $0f, $f0, $0f, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $f0, $00, $03, $f0, $3f, $c0, $fc, $0f, $f0, $00, $30, $0f, $00, $00, $f0, $3f, $c0, $ff, $00, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $00, $00, $fc, $03, $fc, $03, $c0, $ff, $00, $03, $00, $ff, $00, $3f, $03, $fc, $0f, $f0, $0f, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $eb, $ff, $fe, $bf, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $af, $af, $af, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $fe, $fa, $eb, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ea, $aa, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $aa, $bf, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $fe, $ab, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $d5, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $d5, $7f, $ff, $ff, $ff, $ff, $ea, $bf, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $f5, $55, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $f5, $f5, $ff, $ff, $ff, $ff, $fe, $ab, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $f5, $5f, $d7, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $fd, $7f, $7f, $ff, $ff, $ff, $ff, $ea, $af, $ff, $ff, $ff, $ff, $ff, $ff, $fd, $d7, $fd, $7f, $ff
	.byte	$ff, $ff, $ff, $f3, $ff, $ff, $57, $ff, $ff, $ff, $ff, $ff, $fe, $aa, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $75, $ff, $5f, $ff, $ff
	.byte	$ff, $00, $f0, $00, $ff, $f7, $7f, $ff, $ff, $ff, $ff, $ff, $ab, $ab, $ff, $ff, $ff, $ff, $ff, $c0, $d5, $7f, $ff, $fc, $03
	.byte	$ff, $c0, $00, $00, $00, $3f, $77, $ff, $ff, $ff, $ff, $ff, $fa, $fe, $bf, $ff, $ff, $ff, $c3, $c0, $3d, $f7, $00, $0f, $00, $3f
	.byte	$fc, $00, $03, $fc, $00, $35, $7c, $00, $0f, $ff, $ff, $ff, $af, $fb, $ff, $ff, $ff, $00, $00, $0f, $5d, $70, $00, $00, $03
	.byte	$ff, $f3, $00, $d5, $7c, $03, $dd, $fc, $00, $0f, $ff, $ff, $fb, $fc, $af, $ff, $ff, $ff, $f0, $03, $f5, $57, $0f, $c0, $0f, $ff
	.byte	$ff, $ef, $f5, $fd, $ff, $fd, $57, $ff, $ff, $ff, $ff, $fe, $b0, $00, $03, $aa, $ab, $ff, $ff, $ff, $5d, $7f, $ff, $ff, $ab
	.byte	$ff, $fe, $bf, $7f, $df, $ff, $f7, $5f, $aa, $ff, $ea, $fc, $00, $00, $00, $0e, $aa, $aa, $af, $ff, $f7, $d7, $fa, $bf, $eb, $ff
	.byte	$ff, $fb, $d7, $f5, $fa, $af, $5d, $7e, $aa, $aa, $bc, $00, $00, $00, $03, $ea, $ea, $be, $aa, $bf, $55, $5e, $aa, $af, $ef
	.byte	$ff, $fb, $fd, $5f, $ff, $aa, $bd, $57, $fa, $aa, $bf, $00, $00, $00, $00, $0f, $aa, $ea, $aa, $aa, $f7, $dd, $fe, $be, $aa, $ff
	.byte	$ff, $aa, $d7, $7f, $aa, $ab, $ff, $fa, $aa, $ff, $c0, $00, $00, $00, $00, $ff, $ae, $ea, $aa, $bf, $7d, $d7, $fa, $fa, $af
	.byte	$ff, $fa, $ab, $55, $fe, $aa, $af, $ea, $aa, $ff, $00, $00, $00, $00, $00, $03, $ff, $ab, $fa, $bf, $f5, $55, $57, $eb, $ff, $ff
	.byte	$ff, $aa, $b5, $d7, $fe, $aa, $aa, $aa, $ff, $c0, $00, $00, $00, $00, $00, $03, $fa, $aa, $aa, $bf, $d5, $57, $5f, $aa, $af
	.byte	$ff, $ff, $ff, $d7, $57, $fe, $aa, $ab, $fc, $00, $00, $00, $00, $00, $00, $00, $03, $ea, $ea, $aa, $bd, $7d, $f5, $7e, $aa, $ff
	.byte	$ff, $ae, $bd, $57, $d7, $aa, $bf, $fc, $00, $00, $00, $00, $00, $00, $00, $00, $0f, $af, $fa, $aa, $d7, $d5, $55, $fe, $af
	.byte	$ff, $fa, $af, $f5, $55, $7f, $ab, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $3f, $bf, $ab, $fd, $55, $57, $fe, $aa, $ff
	.byte	$ff, $fe, $bf, $ff, $fe, $aa, $fc, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $fe, $fa, $ab, $ff, $ff, $ff, $ea, $bf
	.byte	$ff, $ff, $fa, $bf, $ff, $ea, $ab, $ff, $ac, $00, $00, $00, $00, $00, $00, $00, $00, $3e, $aa, $aa, $ff, $af, $fb, $fa, $ff, $ff
	.byte	$ff, $ab, $ea, $aa, $ae, $aa, $aa, $ff, $fe, $f0, $00, $00, $00, $00, $00, $00, $00, $ff, $ea, $aa, $af, $af, $ea, $fa, $bf
	.byte	$ff, $fa, $ff, $fa, $ab, $fa, $bf, $bf, $af, $ff, $ff, $00, $00, $00, $00, $00, $00, $00, $ff, $ff, $ab, $ff, $af, $eb, $fe, $ff
	.byte	$ff, $aa, $bf, $ff, $ff, $fe, $be, $aa, $ab, $ff, $ff, $f0, $00, $00, $00, $00, $00, $00, $fe, $ff, $ff, $fb, $fa, $fa, $af
	.byte	$ff, $fa, $aa, $bf, $ff, $af, $aa, $aa, $ff, $ba, $aa, $bf, $ff, $c0, $00, $00, $00, $00, $03, $fe, $aa, $ba, $ae, $aa, $aa, $ff
	.byte	$ff, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $aa, $bf, $c0, $00, $00, $00, $00, $03, $fa, $aa, $be, $aa, $aa, $af
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $bf, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
	.byte	$ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $ff
