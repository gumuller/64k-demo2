# IV. Infinite Menger arcade.
# The holes at each scale are three perpendicular square tunnels. Distance
# to their union in the max norm is 1/6 minus the median of |x|, |y|, |z|.
# Centering coordinates on a hole keeps the flight path in empty space.
.section .bss
.balign 32
flight_x: .skip 4
flight_y: .skip 4
flight_z: .skip 4
roll_cos: .skip 4
roll_sin: .skip 4
yaw_cos:  .skip 4
yaw_sin:  .skip 4
tilt_cos: .skip 4
tilt_sin: .skip 4
far_wall: .skip 4
gate:     .skip 4
backlight:.skip 4
window:   .skip 4
exit_z:   .skip 4
.text
menger:
    sub rsp,8
    value backlight,1
    value window,1
    movss xmm0,[phase]
    sf ucomiss,xmm0,28
    jb .deep_sky
    # In the last bar the blue glow at the end of the arcade resolves
    # into the next pattern. Bring the finite exit plane towards the eye.
    sf subss,xmm0,32
    movss [phase],xmm0
    mulss xmm0,xmm0
    sf mulss,xmm0,0.25
    movss [exit_z],xmm0
    call prism
    movss xmm0,[phase]
    sf addss,xmm0,32
    movss [phase],xmm0
    movss xmm0,[riser]
    movss [window],xmm0
    sf movss,xmm1,1
    subss xmm1,xmm0
    mulss xmm1,xmm1
    movss [backlight],xmm1
    sf mulss,xmm0,-0.14
    sf addss,xmm0,0.33
    movss [halo],xmm0
    jmp .arcade
.deep_sky:
    value dust_level,0.055
    call outer_space
    value star_light,2.1
    value star_speed,0.43
    movss xmm0,[phase]
    sf mulss,xmm0,0.038
    movss [star_dist],xmm0
    call starfield
.arcade:
    add rsp,8
    movss xmm0,[phase]
    sf mulss,xmm0,146
    lookup xmm1,xmm0
    sf mulss,xmm1,0.12
    sf addss,xmm1,1.98
    # Approach from deep inside the preceding eclipse.
    movss xmm2,[phase]
    minss xmm2,[zeros]
    mulss xmm2,xmm2
    sf mulss,xmm2,0.24
    addss xmm1,xmm2
    movss xmm2,[phase]
    sf subss,xmm2,16
    maxss xmm2,[zeros]
    movaps xmm3,xmm2
    sf mulss,xmm3,0.47
    sf addss,xmm3,0.5
    movss [far_wall],xmm3
    sf mulss,xmm2,0.22
    subss xmm1,xmm2
    movss xmm2,[kick]
    sf mulss,xmm2,0.056
    subss xmm1,xmm2
    # Hold the last face square to the camera just before entering it.
    sf movss,xmm2,22
    subss xmm2,[phase]
    sf mulss,xmm2,0.25
    maxss xmm2,[zeros]
    minss xmm2,[ones]
    movss xmm3,[phase]
    sf subss,xmm3,22
    sf mulss,xmm3,173
    mulss xmm3,xmm2
    lookup xmm4,xmm3
    lookup xmm5,xmm3,1024
    movss [yaw_sin],xmm4
    movss [yaw_cos],xmm5
    lookup xmm6,xmm0
    sf mulss,xmm6,318
    sf addss,xmm6,283
    mulss xmm6,xmm2
    lookup xmm7,xmm6
    lookup xmm8,xmm6,1024
    movss [tilt_cos],xmm8
    movss [tilt_sin],xmm7
    mulss xmm4,xmm1
    mulss xmm5,xmm1
    mulss xmm7,xmm5
    mulss xmm8,xmm5
    xorps xmm8,[signbit]
    movss [flight_z],xmm8
    sf movss,xmm3,1
    subss xmm3,xmm2
    sf mulss,xmm3,0.085
    lookup xmm1,xmm0
    mulss xmm1,xmm3
    subss xmm1,xmm4
    movss [flight_x],xmm1
    sf mulss,xmm0,1.56
    lookup xmm1,xmm0,1024
    mulss xmm1,xmm3
    subss xmm1,xmm7
    movss [flight_y],xmm1
    movss xmm1,[phase]
    sf ucomiss,xmm1,28
    jb 1f
    movss xmm1,[flight_z]
    addss xmm1,[exit_z]
    movss [far_wall],xmm1
    movss xmm1,[backlight]
    movss xmm2,[flight_x]
    mulss xmm2,xmm1
    movss [flight_x],xmm2
    mulss xmm1,[flight_y]
    movss [flight_y],xmm1
1:
    movss xmm0,[phase]
    sf mulss,xmm0,92
    lookup xmm1,xmm0
    sf mulss,xmm1,203
    addss xmm1,xmm0
    lookup xmm0,xmm1
    sf mulss,xmm0,0.00196
    movss [roll_sin],xmm0
    lookup xmm0,xmm1,1024
    sf mulss,xmm0,0.00196
    movss [roll_cos],xmm0
    movss xmm0,[snare]
    sf mulss,xmm0,0.73
    sf addss,xmm0,0.68
    movss [gate],xmm0
    mov edi,offset menger_row
    jmp screen

.macro med3 dst,x,y,z,a,b
    vmaxps \a,\x,\y
    vminps \b,\x,\y
    vmaxps \b,\b,\z
    vminps \dst,\a,\b
.endm
.macro wrap3
    .irp i,0,1,2
        vroundps ymm3,ymm\i,8
        vsubps ymm\i,ymm\i,ymm3
        absv ymm\i,ymm\i
    .endr
.endm
.macro hole n,scale
    .if \n
    .irp i,0,1,2
        vmulps ymm\i,ymm\i,ymm6
        vsubps ymm3,ymm\i,ymm7
        absv ymm3,ymm3
        vminps ymm\i,ymm\i,ymm3
    .endr
    .endif
    med3 ymm3,ymm0,ymm1,ymm2,ymm4,ymm5
    vsubps ymm3,ymm15,ymm3
    .if \n
        vf vmulps,ymm3,ymm3,\scale
        vmaxps ymm8,ymm8,ymm3
    .else
        vmovaps ymm8,ymm3
    .endif
.endm

menger_row:
    raster
    sub rsp,96
    vmovups [rsp+32],ymm15

    splat ymm6,3
    vmovaps ymm7,[ones]
    splat ymm15,0.166666667
.cast:
    vmovups [rsp],ymm14
    vmovaps ymm9,ymm14
    vmovups ymm10,[rsp+32]
    vx ymm0,roll_cos
    vx ymm1,roll_sin
    rotate2 ymm9,ymm10,ymm0,ymm1,ymm2
    vx ymm0,yaw_cos
    vx ymm1,yaw_sin
    vmovaps ymm11,ymm0
    vfnmadd231ps ymm11,ymm9,ymm1
    vfmadd213ps ymm9,ymm0,ymm1
    vx ymm0,tilt_cos
    vx ymm1,tilt_sin
    rotate2 ymm11,ymm10,ymm0,ymm1,ymm2
    absv ymm0,ymm9
    absv ymm1,ymm10
    absv ymm2,ymm11
    vmaxps ymm0,ymm0,ymm1
    vmaxps ymm0,ymm0,ymm2
    vrcpps ymm0,ymm0
    vf vmulps,ymm0,ymm0,0.978
    vmovups [rsp+64],ymm0
    vxorps ymm12,ymm12,ymm12
    vxorps ymm13,ymm13,ymm13
    mov edx,52
.march:
    vx ymm0,flight_x
    vx ymm1,flight_y
    vfmadd231ps ymm0,ymm9,ymm12
    vfmadd231ps ymm1,ymm10,ymm12
    vx ymm2,flight_z
    vfmadd231ps ymm2,ymm11,ymm12
    absv ymm14,ymm0
    absv ymm4,ymm1
    vmaxps ymm14,ymm14,ymm4
    vxorps ymm3,ymm2,[signbit]
    vmaxps ymm14,ymm14,ymm3
    vf vsubps,ymm14,ymm14,0.5
    vx ymm3,far_wall
    vsubps ymm3,ymm2,ymm3
    vmaxps ymm14,ymm14,ymm3
    wrap3
    hole 0,1
    hole 1,0.3333333333
    hole 2,0.1111111111
    hole 3,0.037037037
    vmaxps ymm8,ymm8,ymm14
    vf vmulps,ymm0,ymm12,0.00011
    vf vaddps,ymm0,ymm0,0.000022
    vcmplt_oqps ymm0,ymm0,ymm8
    splat ymm1,3.8
    vcmplt_oqps ymm1,ymm12,ymm1
    vandps ymm0,ymm0,ymm1
    vmovmskps eax,ymm0
    test eax,eax
    jz .surface
    vandps ymm8,ymm8,ymm0
    vfmadd231ps ymm12,ymm8,[rsp+64]
    vandps ymm0,ymm0,ymm7
    vaddps ymm13,ymm13,ymm0
    dec edx
    jne .march
.surface:
    # Face id and light leaking around the internal seams.
    vx ymm0,flight_x
    vx ymm1,flight_y
    vx ymm2,flight_z
    vfmadd231ps ymm0,ymm9,ymm12
    vfmadd231ps ymm1,ymm10,ymm12
    vfmadd231ps ymm2,ymm11,ymm12
    vaddps ymm8,ymm0,ymm1
    vaddps ymm9,ymm2,ymm1
    vf vmulps,ymm8,ymm8,600
    vf vmulps,ymm9,ymm9,600
    sample ymm10,ymm8,ymm9,ymm4,ymm5
    vf vmulps,ymm10,ymm10,0.62
    vf vaddps,ymm10,ymm10,0.89
    vf vfnmadd231ps,ymm10,ymm0,0.68
    vf vfnmadd231ps,ymm10,ymm1,0.83
    vf vmaxps,ymm10,ymm10,0.069
    vmulps ymm10,ymm10,ymm10
    .irp i,0,1,2
        vf vmulps,ymm\i,ymm\i,27
        vf vsubps,ymm\i,ymm\i,0.5
    .endr
    wrap3
    med3 ymm8,ymm0,ymm1,ymm2,ymm4,ymm5
    .irp i,0,1,2
        vmulps ymm\i,ymm\i,ymm6
    .endr
    wrap3
    vminps ymm4,ymm0,ymm1
    vminps ymm4,ymm4,ymm2
    vcmpeqps ymm0,ymm0,ymm4
    vcmpeqps ymm1,ymm1,ymm4
    vandps ymm0,ymm0,ymm7
    vandps ymm1,ymm1,ymm7
    vmulps ymm3,ymm8,ymm8
    vf vaddps,ymm3,ymm3,0.00093
    vrcpps ymm3,ymm3
    vf vmulps,ymm3,ymm3,0.000393
    vx ymm4,gate
    vmulps ymm3,ymm3,ymm4
    vf vmulps,ymm8,ymm12,0.64
    vx ymm9,phase
    vf vfnmadd231ps,ymm8,ymm9,0.25
    wave ymm8,ymm8,ymm4,ymm5
    vf vaddps,ymm8,ymm8,1.15
    vmulps ymm8,ymm8,ymm8
    vmulps ymm3,ymm3,ymm8
    # Step-count occlusion, range fog and steel reflections.
    vmulps ymm4,ymm13,ymm13
    vf vmulps,ymm4,ymm4,0.0145
    vf vaddps,ymm4,ymm4,0.73
    vrcpps ymm4,ymm4
    vmulps ymm10,ymm10,ymm4
    vf vmulps,ymm5,ymm0,0.01
    vf vfmadd231ps,ymm5,ymm1,0.405
    vf vaddps,ymm5,ymm5,0.006
    vmulps ymm5,ymm5,ymm10
    vf vfmadd231ps,ymm5,ymm3,0.006
    vf vmulps,ymm8,ymm0,0.062
    vf vfmadd231ps,ymm8,ymm1,0.132
    vf vaddps,ymm8,ymm8,0.016
    vmulps ymm8,ymm8,ymm10
    vf vfmadd231ps,ymm8,ymm3,0.71
    vf vmulps,ymm9,ymm0,0.11
    vf vfmadd231ps,ymm9,ymm1,0.012
    vf vaddps,ymm9,ymm9,0.061
    vmulps ymm9,ymm9,ymm10
    vf vfmadd231ps,ymm9,ymm3,1.47
    # Turquoise backlight in the unoccupied part of the frame.
    vf vminps,ymm2,ymm12,3.8
    vmulps ymm2,ymm2,ymm2
    vmulps ymm2,ymm2,ymm2
    vf vfmadd231ps,ymm5,ymm2,0.000045
    vf vfmadd231ps,ymm8,ymm2,0.000356
    vf vfmadd231ps,ymm9,ymm2,0.00095
    splat ymm1,3.8
    vcmplt_oqps ymm1,ymm12,ymm1
    vandps ymm1,ymm1,ymm7
    vmovups ymm2,[rsp]
    vmovups ymm3,[rsp+32]
    vmulps ymm2,ymm2,ymm2
    vfmadd231ps ymm2,ymm3,ymm3
    vf vaddps,ymm2,ymm2,4400
    vrcpps ymm2,ymm2
    vf vmulps,ymm2,ymm2,12500
    vx ymm3,backlight
    vmulps ymm2,ymm2,ymm3
    vsubps ymm3,ymm7,ymm1
    vmulps ymm3,ymm3,ymm2
    vf vmulps,ymm2,ymm3,0.039
    vfmadd213ps ymm5,ymm1,ymm2
    vf vmulps,ymm2,ymm3,0.219
    vfmadd213ps ymm8,ymm1,ymm2
    vf vmulps,ymm2,ymm3,0.46
    vfmadd213ps ymm9,ymm1,ymm2
    splat ymm1,3.8
    vcmpge_oqps ymm14,ymm12,ymm1
    vmovmskps eax,ymm14
    test eax,eax
    je 1f
    # Keep the moving background in and around the openings.
    .irp i,0,1,2,3
        vmovaps ymm\i,[rsi+32*\i]
    .endr
    vunpcklps ymm4,ymm0,ymm1
    vunpckhps ymm0,ymm0,ymm1
    vunpcklps ymm1,ymm2,ymm3
    vunpckhps ymm2,ymm2,ymm3
    # Two four-pixel halves are interleaved by unpacking. The resulting
    # order is 0,2,4,6,1,3,5,7 and is restored before blending.
    vshufps ymm3,ymm4,ymm1,0x44
    vshufps ymm4,ymm4,ymm1,0xee
    vshufps ymm0,ymm0,ymm2,0x44
    vmovaps ymm1,[packorder]
    vpermd ymm3,ymm1,ymm3
    vpermd ymm4,ymm1,ymm4
    vpermd ymm0,ymm1,ymm0
    vandps ymm3,ymm3,ymm14
    vandps ymm4,ymm4,ymm14
    vandps ymm0,ymm0,ymm14
    vx ymm1,window
    vfmadd231ps ymm5,ymm1,ymm3
    vfmadd231ps ymm8,ymm1,ymm4
    vfmadd231ps ymm9,ymm1,ymm0
1:  put8 rsi,ymm5,ymm8,ymm9,ymm1,ymm2,ymm3,ymm4
    vmovups ymm14,[rsp]
    vf vaddps,ymm14,ymm14,8
    add rsi,128
    dec ecx
    jne .cast
    add rsp,96
    ret
