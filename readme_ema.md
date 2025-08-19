# Achilles notes

## communication
- TCP/IP interface
- 10.30.203.126

## Achilles specifics
- continuous torque: 40 Nm
- max active torque <2s: 80 Nm
- max velocity: 3.9 rad/s

## torque sensor
- typical noise: 0.02 Nm
- max measured torque: 80 Nm

## states
- pre-init
- init: initialization procedure during which the system is slowly moved through the full motion range
  - determination of hw endstop location
  - gravitational torque estimation. The system automatically compensates for these gravitational torques during operation.
- off: no current is sent to the actuator. the system can be rotated freely. The gearbox friction and inertia are present.
- fixed: keep hold of current position
- position: torque is measured but used for the control of the actuator.
- torque
- reset: after reset the system goes to OFF

## lights
- green, 0, disabled
- enabled, 2, red
- blue 0 or 2, safety relay tripped & needs to be reset

## api
![alt text](image.png)

![alt text](image-1.png)

![alt text](image-2.png)