.class public Lcom/magicporter/aodkeepon/AodKeepOnHook$13;
.super Lde/robv/android/xposed/XC_MethodHook;

.method public constructor <init>()V
    .registers 1
    invoke-direct {p0}, Lde/robv/android/xposed/XC_MethodHook;-><init>()V
    return-void
.end method

.method public beforeHookedMethod(Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;)V
    .registers 12
    :try_start_0
    invoke-static {}, Lcom/magicporter/aodkeepon/AodKeepOnHook;->isForceDisabled()Z
    move-result v0
    if-eqz v0, :cond_go
    return-void
    :cond_go
    iget-object v0, p1, Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;->args:[Ljava/lang/Object;
    const/4 v1, 0x0
    aget-object v2, v0, v1
    check-cast v2, Ljava/lang/Float;
    invoke-virtual {v2}, Ljava/lang/Float;->floatValue()F
    move-result v2
    const/4 v3, 0x0
    cmpl-float v3, v2, v3
    if-lez v3, :cond_done
    iget-object v3, p1, Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;->thisObject:Ljava/lang/Object;
    const-string v4, "mMinDozeBrightnessFloat"
    invoke-static {v3, v4}, Lde/robv/android/xposed/XposedHelpers;->getFloatField(Ljava/lang/Object;Ljava/lang/String;)F
    move-result v4
    const-string v5, "mMaxDozeBrightnessFloat"
    invoke-static {v3, v5}, Lde/robv/android/xposed/XposedHelpers;->getFloatField(Ljava/lang/Object;Ljava/lang/String;)F
    move-result v5
    const-string v6, "mScreenBrightnessRangeMinimum"
    invoke-static {v3, v6}, Lde/robv/android/xposed/XposedHelpers;->getFloatField(Ljava/lang/Object;Ljava/lang/String;)F
    move-result v6
    invoke-static {v4}, Lcom/android/internal/display/BrightnessSynchronizer;->brightnessFloatToInt(F)I
    move-result v7
    sput v7, Lcom/magicporter/aodkeepon/AodKeepOnHook;->minDozeInt:I
    invoke-static {v5}, Lcom/android/internal/display/BrightnessSynchronizer;->brightnessFloatToInt(F)I
    move-result v7
    sput v7, Lcom/magicporter/aodkeepon/AodKeepOnHook;->maxDozeInt:I
    cmpl-float v6, v2, v6
    const/4 v7, 0x0
    if-lez v6, :cond_want
    const/4 v7, 0x1
    :cond_want
    sput-boolean v7, Lcom/magicporter/aodkeepon/AodKeepOnHook;->wantHbm:Z
    const-string v6, "AODKeepOnTest"
    new-instance v7, Ljava/lang/StringBuilder;
    invoke-direct {v7}, Ljava/lang/StringBuilder;-><init>()V
    const-string v8, "auto clamp "
    invoke-virtual {v7, v8}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    invoke-virtual {v7, v2}, Ljava/lang/StringBuilder;->append(F)Ljava/lang/StringBuilder;
    const-string v8, " wantHbm="
    invoke-virtual {v7, v8}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    sget-boolean v8, Lcom/magicporter/aodkeepon/AodKeepOnHook;->wantHbm:Z
    invoke-virtual {v7, v8}, Ljava/lang/StringBuilder;->append(Z)Ljava/lang/StringBuilder;
    const-string v8, " min="
    invoke-virtual {v7, v8}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    sget v8, Lcom/magicporter/aodkeepon/AodKeepOnHook;->minDozeInt:I
    invoke-virtual {v7, v8}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;
    const-string v8, " max="
    invoke-virtual {v7, v8}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    sget v8, Lcom/magicporter/aodkeepon/AodKeepOnHook;->maxDozeInt:I
    invoke-virtual {v7, v8}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;
    invoke-virtual {v7}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;
    move-result-object v7
    invoke-static {v6, v7}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I
    :cond_done
    :try_end_0
    .catch Ljava/lang/Throwable; {:try_start_0 .. :try_end_0} :catch_0
    return-void
    :catch_0
    move-exception v0
    const-string v1, "AODKeepOnTest"
    invoke-virtual {v0}, Ljava/lang/Throwable;->toString()Ljava/lang/String;
    move-result-object v0
    invoke-static {v1, v0}, Landroid/util/Log;->e(Ljava/lang/String;Ljava/lang/String;)I
    return-void
.end method
