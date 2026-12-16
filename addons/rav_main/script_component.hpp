#define COMPONENT main
#define COMPONENT_BEAUTIFIED Main
#define PREFIX rav
#define QUOTE(var1) #var1
#define QQUOTE(var1) QUOTE(var1)
#define GVAR(var1) PREFIX##_##var1
#define QGVAR(var1) QUOTE(GVAR(var1))
