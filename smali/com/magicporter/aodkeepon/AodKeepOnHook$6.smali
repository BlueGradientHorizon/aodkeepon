.class public Lcom/magicporter/aodkeepon/AodKeepOnHook$6;
.super Lde/robv/android/xposed/XC_MethodHook;

.method public constructor <init>()V
    .registers 1
    invoke-direct {p0}, Lde/robv/android/xposed/XC_MethodHook;-><init>()V
    return-void
.end method

.method public beforeHookedMethod(Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;)V
    .registers 16
    :try_start_0
    iget-object v0, p1, Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;->args:[Ljava/lang/Object;
    const/4 v1, 0x0
    aget-object v2, v0, v1
    check-cast v2, Ljava/lang/Integer;
    invoke-virtual {v2}, Ljava/lang/Integer;->intValue()I
    move-result v2
    const/4 v1, 0x0
    sput-boolean v1, Lcom/magicporter/aodkeepon/AodKeepOnHook;->allowHbm:Z
    const/4 v1, 0x2
    if-ne v2, v1, :cond_check_doze
    iget-object v1, p1, Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;->thisObject:Ljava/lang/Object;
    const-string v3, "val$oldState"
    invoke-static {v1, v3}, Lde/robv/android/xposed/XposedHelpers;->getIntField(Ljava/lang/Object;Ljava/lang/String;)I
    move-result v1
    const/4 v3, 0x4
    if-ne v1, v3, :cond_check_doze
    new-instance v3, Ljava/io/FileOutputStream;
    const-string v4, "/sys/class/backlight/panel0-backlight/brightness"
    invoke-direct {v3, v4}, Ljava/io/FileOutputStream;-><init>(Ljava/lang/String;)V
    const-string v4, "64"
    invoke-virtual {v4}, Ljava/lang/String;->getBytes()[B
    move-result-object v4
    invoke-virtual {v3, v4}, Ljava/io/FileOutputStream;->write([B)V
    invoke-virtual {v3}, Ljava/io/FileOutputStream;->close()V
    const-string v4, "AODKeepOnTest"
    const-string v5, "prewrite brightness 64 ok"
    invoke-static {v4, v5}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I
    :cond_check_doze
    const/4 v1, 0x3
    if-ne v2, v1, :cond_done
    iget-object v2, p1, Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;->thisObject:Ljava/lang/Object;
    const-string v3, "val$physicalDisplayId"
    invoke-static {v2, v3}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v3
    check-cast v3, Ljava/lang/Long;
    invoke-virtual {v3}, Ljava/lang/Long;->longValue()J
    move-result-wide v4
    const-string v3, "this$1"
    invoke-static {v2, v3}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v3
    const-string v6, "this$0"
    invoke-static {v3, v6}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v3
    const-string v6, "mDisplayFeatureManagerServiceImpl"
    invoke-static {v3, v6}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v8
    if-nez v8, :cond_have_mgr
    return-void
    :cond_have_mgr
    invoke-static {}, Lcom/magicporter/aodkeepon/AodKeepOnHook;->isForceDisabled()Z
    move-result v6
    if-eqz v6, :cond_auto
    const-string v6, "mAodBrightness"
    invoke-static {v3, v6}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v6
    check-cast v6, Ljava/lang/Float;
    invoke-virtual {v6}, Ljava/lang/Float;->floatValue()F
    move-result v6
    const/4 v7, 0x0
    cmpl-float v7, v6, v7
    if-lez v7, :cond_done
    invoke-static {v6}, Lcom/android/internal/display/BrightnessSynchronizer;->brightnessFloatToInt(F)I
    move-result v7
    goto :do_update
    :cond_auto
    sget-boolean v6, Lcom/magicporter/aodkeepon/AodKeepOnHook;->wantHbm:Z
    if-eqz v6, :cond_auto_lbm
    goto :cond_done
    :cond_auto_lbm
    sget v7, Lcom/magicporter/aodkeepon/AodKeepOnHook;->minDozeInt:I
    if-gtz v7, :do_update
    const-string v6, "mAodBrightness"
    invoke-static {v3, v6}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v6
    check-cast v6, Ljava/lang/Float;
    invoke-virtual {v6}, Ljava/lang/Float;->floatValue()F
    move-result v6
    const/4 v11, 0x0
    cmpl-float v11, v6, v11
    if-lez v11, :cond_done
    invoke-static {v6}, Lcom/android/internal/display/BrightnessSynchronizer;->brightnessFloatToInt(F)I
    move-result v7
    :do_update
    const/4 v9, 0x2
    new-array v9, v9, [Ljava/lang/Object;
    const/4 v10, 0x0
    invoke-static {v4, v5}, Ljava/lang/Long;->valueOf(J)Ljava/lang/Long;
    move-result-object v11
    aput-object v11, v9, v10
    const/4 v10, 0x1
    invoke-static {v7}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;
    move-result-object v11
    aput-object v11, v9, v10
    const-string v10, "updateDozeBrightness"
    invoke-static {v8, v10, v9}, Lde/robv/android/xposed/XposedHelpers;->callMethod(Ljava/lang/Object;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/Object;
    const-string v9, "AODKeepOnTest"
    new-instance v10, Ljava/lang/StringBuilder;
    invoke-direct {v10}, Ljava/lang/StringBuilder;-><init>()V
    const-string v11, "pre-applied doze brightness "
    invoke-virtual {v10, v11}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    invoke-virtual {v10, v7}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;
    invoke-virtual {v10}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;
    move-result-object v10
    invoke-static {v9, v10}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I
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

.method public afterHookedMethod(Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;)V
    .registers 14
    :try_start_0
    invoke-static {}, Lcom/magicporter/aodkeepon/AodKeepOnHook;->isForceDisabled()Z
    move-result v0
    if-eqz v0, :cond_check
    return-void
    :cond_check
    iget-object v0, p1, Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;->args:[Ljava/lang/Object;
    const/4 v1, 0x0
    aget-object v2, v0, v1
    check-cast v2, Ljava/lang/Integer;
    invoke-virtual {v2}, Ljava/lang/Integer;->intValue()I
    move-result v2
    const/4 v1, 0x4
    if-ne v2, v1, :cond_done
    const-wide/16 v2, 0x78
    invoke-static {v2, v3}, Ljava/lang/Thread;->sleep(J)V
    iget-object v2, p1, Lde/robv/android/xposed/XC_MethodHook$MethodHookParam;->thisObject:Ljava/lang/Object;
    const-string v3, "val$physicalDisplayId"
    invoke-static {v2, v3}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v3
    check-cast v3, Ljava/lang/Long;
    invoke-virtual {v3}, Ljava/lang/Long;->longValue()J
    move-result-wide v4
    const-string v3, "this$1"
    invoke-static {v2, v3}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v3
    const-string v6, "this$0"
    invoke-static {v3, v6}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v3
    const-string v6, "mDisplayFeatureManagerServiceImpl"
    invoke-static {v3, v6}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v8
    if-nez v8, :cond_have_mgr
    return-void
    :cond_have_mgr
    const/4 v6, 0x1
    sput-boolean v6, Lcom/magicporter/aodkeepon/AodKeepOnHook;->allowHbm:Z
    sget-boolean v6, Lcom/magicporter/aodkeepon/AodKeepOnHook;->wantHbm:Z
    if-eqz v6, :cond_lbm_done
    sget v7, Lcom/magicporter/aodkeepon/AodKeepOnHook;->maxDozeInt:I
    if-gtz v7, :have_target
    const/16 v7, 0x3c7
    :have_target
    const/4 v9, 0x2
    new-array v9, v9, [Ljava/lang/Object;
    const/4 v10, 0x0
    invoke-static {v4, v5}, Ljava/lang/Long;->valueOf(J)Ljava/lang/Long;
    move-result-object v11
    aput-object v11, v9, v10
    const/4 v10, 0x1
    invoke-static {v7}, Ljava/lang/Integer;->valueOf(I)Ljava/lang/Integer;
    move-result-object v11
    aput-object v11, v9, v10
    const-string v10, "updateDozeBrightness"
    invoke-static {v8, v10, v9}, Lde/robv/android/xposed/XposedHelpers;->callMethod(Ljava/lang/Object;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/Object;
    const-string v9, "AODKeepOnTest"
    new-instance v10, Ljava/lang/StringBuilder;
    invoke-direct {v10}, Ljava/lang/StringBuilder;-><init>()V
    const-string v11, "deferred hbm "
    invoke-virtual {v10, v11}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    invoke-virtual {v10, v7}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;
    const-string v11, " after doze_suspend"
    invoke-virtual {v10, v11}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;
    invoke-virtual {v10}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;
    move-result-object v10
    invoke-static {v9, v10}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I
    goto :cond_done
    :cond_lbm_done
    const-string v6, "AODKeepOnTest"
    const-string v7, "lbm cycle, doze brightness allowed after doze_suspend"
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
