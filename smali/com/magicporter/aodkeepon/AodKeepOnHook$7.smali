.class public Lcom/magicporter/aodkeepon/AodKeepOnHook$7;
.super Lde/robv/android/xposed/XC_MethodHook;

.method public constructor <init>()V
    .registers 1
    invoke-direct {p0}, Lde/robv/android/xposed/XC_MethodHook;-><init>()V
    return-void
.end method

.method public beforeHookedMethod(Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;)V
    .registers 8
    :try_start_0
    iget-object v0, p1, Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;->args:[Ljava/lang/Object;
    const/4 v1, 0x0
    aget-object v2, v0, v1
    check-cast v2, Ljava/lang/Float;
    invoke-virtual {v2}, Ljava/lang/Float;->floatValue()F
    move-result v2
    iget-object v3, p1, Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;->thisObject:Ljava/lang/Object;
    sput-object v3, Lcom/magicporter/aodkeepon/AodKeepOnHook;->animObj:Ljava/lang/Object;
    invoke-static {v2}, Lcom/magicporter/aodkeepon/AodKeepOnHook;->applyAodOffset(F)V
    :try_end_0
    .catch Ljava/lang/Throwable; {:try_start_0 .. :try_end_0} :catch_0
    return-void
    :catch_0
    move-exception v0
    return-void
.end method
