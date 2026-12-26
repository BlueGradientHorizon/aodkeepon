.class public Lcom/magicporter/aodkeepon/AodKeepOnHook$9;
.super Lde/robv/android/xposed/XC_MethodHook;

.method public constructor <init>()V
    .registers 1
    invoke-direct {p0}, Lde/robv/android/xposed/XC_MethodHook;-><init>()V
    return-void
.end method

.method public beforeHookedMethod(Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;)V
    .registers 2
    iget-object v0, p1, Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;->thisObject:Ljava/lang/Object;
    sput-object v0, Lcom/magicporter/aodkeepon/AodKeepOnHook;->hostObj:Ljava/lang/Object;
    return-void
.end method
