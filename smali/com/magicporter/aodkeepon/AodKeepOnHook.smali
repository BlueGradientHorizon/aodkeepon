.class public Lcom/magicporter/aodkeepon/AodKeepOnHook;
.super Ljava/lang/Object;
.implements Lde/robv/android/xposed/IXposedHookLoadPackage;

.field public static hostObj:Ljava/lang/Object;

.field public static hostInstalled:Z

.field public static animObj:Ljava/lang/Object;

.field public static allowHbm:Z

.field public static wantHbm:Z

.field public static minDozeInt:I

.field public static maxDozeInt:I

.method public constructor <init>()V
    .registers 1
    invoke-direct {p0}, Ljava/lang/Object;-><init>()V
    return-void
.end method

.method public handleLoadPackage(Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;)V
    .registers 6
    iget-object v0, p1, Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;->packageName:Ljava/lang/String;
    const-string v1, "android"
    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v0
    if-eqz v0, :cond_sysui
    iget-object v0, p1, Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;->classLoader:Ljava/lang/ClassLoader;
    new-instance v1, Lcom/magicporter/aodkeepon/AodKeepOnHook$6;
    invoke-direct {v1}, Lcom/magicporter/aodkeepon/AodKeepOnHook$6;-><init>()V
    const/4 v2, 0x2
    new-array v3, v2, [Ljava/lang/Object;
    const/4 v2, 0x0
    sget-object v4, Ljava/lang/Integer;->TYPE:Ljava/lang/Class;
    aput-object v4, v3, v2
    const/4 v2, 0x1
    aput-object v1, v3, v2
    const-string v1, "com.android.server.display.LocalDisplayAdapter$LocalDisplayDevice$2"
    const-string v2, "setDisplayState"
    invoke-static {v1, v0, v2, v3}, Lde/robv/android/xposed/XposedHelpers;->findAndHookMethod(Ljava/lang/String;Ljava/lang/ClassLoader;Ljava/lang/String;[Ljava/lang/Object;)Lde/robv/android/xposed/XC_MethodHook$Unhook;
    new-instance v1, Lcom/magicporter/aodkeepon/AodKeepOnHook$11;
    invoke-direct {v1}, Lcom/magicporter/aodkeepon/AodKeepOnHook$11;-><init>()V
    const/4 v2, 0x3
    new-array v3, v2, [Ljava/lang/Object;
    const/4 v2, 0x0
    sget-object v4, Ljava/lang/Long;->TYPE:Ljava/lang/Class;
    aput-object v4, v3, v2
    const/4 v2, 0x1
    sget-object v4, Ljava/lang/Integer;->TYPE:Ljava/lang/Class;
    aput-object v4, v3, v2
    const/4 v2, 0x2
    aput-object v1, v3, v2
    const-string v1, "com.android.server.display.DisplayFeatureManagerService"
    const-string v2, "setDozeBrightness"
    invoke-static {v1, v0, v2, v3}, Lde/robv/android/xposed/XposedHelpers;->findAndHookMethod(Ljava/lang/String;Ljava/lang/ClassLoader;Ljava/lang/String;[Ljava/lang/Object;)Lde/robv/android/xposed/XC_MethodHook$Unhook;
    new-instance v1, Lcom/magicporter/aodkeepon/AodKeepOnHook$13;
    invoke-direct {v1}, Lcom/magicporter/aodkeepon/AodKeepOnHook$13;-><init>()V
    const/4 v2, 0x2
    new-array v3, v2, [Ljava/lang/Object;
    const/4 v2, 0x0
    sget-object v4, Ljava/lang/Float;->TYPE:Ljava/lang/Class;
    aput-object v4, v3, v2
    const/4 v2, 0x1
    aput-object v1, v3, v2
    const-string v1, "com.android.server.display.brightness.strategy.DozeBrightnessStrategyImpl"
    const-string v2, "clampDozeBrightness"
    invoke-static {v1, v0, v2, v3}, Lde/robv/android/xposed/XposedHelpers;->findAndHookMethod(Ljava/lang/String;Ljava/lang/ClassLoader;Ljava/lang/String;[Ljava/lang/Object;)Lde/robv/android/xposed/XC_MethodHook$Unhook;
    return-void

    :cond_sysui
    iget-object v0, p1, Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;->packageName:Ljava/lang/String;
    const-string v1, "com.android.systemui"
    invoke-virtual {v1, v0}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v0
    if-nez v0, :cond_go
    return-void

    :cond_go
    iget-object v0, p1, Lde/robv/android/xposed/callbacks/XC_LoadPackage$LoadPackageParam;->classLoader:Ljava/lang/ClassLoader;
    invoke-static {v0}, Lcom/magicporter/aodkeepon/AodKeepOnHook;->installClock(Ljava/lang/ClassLoader;)V
    new-instance v1, Lcom/magicporter/aodkeepon/AodKeepOnHook$1;
    invoke-direct {v1}, Lcom/magicporter/aodkeepon/AodKeepOnHook$1;-><init>()V
    const/4 v2, 0x1
    new-array v3, v2, [Ljava/lang/Object;
    const/4 v2, 0x0
    aput-object v1, v3, v2
    const-string v1, "com.android.keyguard.doze.MiuiDozeService"
    const-string v2, "onDreamingStarted"
    invoke-static {v1, v0, v2, v3}, Lde/robv/android/xposed/XposedHelpers;->findAndHookMethod(Ljava/lang/String;Ljava/lang/ClassLoader;Ljava/lang/String;[Ljava/lang/Object;)Lde/robv/android/xposed/XC_MethodHook$Unhook;
    return-void
.end method

.method public static applyAodOffset(F)V
    .registers 4
    :try_start_0
    sget-object v0, Lcom/magicporter/aodkeepon/AodKeepOnHook;->hostObj:Ljava/lang/Object;
    if-nez v0, :cond_go
    return-void
    :cond_go
    const-string v1, "mContainer"
    invoke-static {v0, v1}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v0
    if-eqz v0, :cond_done
    check-cast v0, Landroid/view/View;
    invoke-virtual {v0, p0}, Landroid/view/View;->setTranslationY(F)V
    :cond_done
    :try_end_0
    .catch Ljava/lang/Throwable; {:try_start_0 .. :try_end_0} :catch_0
    return-void
    :catch_0
    move-exception v0
    return-void
.end method

.method public static installHost(Ljava/lang/Object;)V
    .registers 9
    :try_start_0
    sget-boolean v0, Lcom/magicporter/aodkeepon/AodKeepOnHook;->hostInstalled:Z
    if-eqz v0, :cond_go
    return-void
    :cond_go
    const-string v0, "mDozePlugin"
    invoke-static {p0, v0}, Lde/robv/android/xposed/XposedHelpers;->getObjectField(Ljava/lang/Object;Ljava/lang/String;)Ljava/lang/Object;
    move-result-object v0
    if-nez v0, :cond_cl
    return-void
    :cond_cl
    invoke-virtual {v0}, Ljava/lang/Object;->getClass()Ljava/lang/Class;
    move-result-object v0
    invoke-virtual {v0}, Ljava/lang/Class;->getClassLoader()Ljava/lang/ClassLoader;
    move-result-object v0
    const-string v1, "com.miui.aod.DozeHost"
    invoke-virtual {v0, v1}, Ljava/lang/ClassLoader;->loadClass(Ljava/lang/String;)Ljava/lang/Class;
    move-result-object v1
    const/4 v2, 0x3
    new-array v3, v2, [Ljava/lang/Object;
    const/4 v2, 0x0
    sget-object v4, Ljava/lang/Long;->TYPE:Ljava/lang/Class;
    aput-object v4, v3, v2
    const/4 v2, 0x1
    const-class v4, Ljava/lang/String;
    aput-object v4, v3, v2
    const/4 v2, 0x2
    new-instance v4, Lcom/magicporter/aodkeepon/AodKeepOnHook$3;
    invoke-direct {v4}, Lcom/magicporter/aodkeepon/AodKeepOnHook$3;-><init>()V
    aput-object v4, v3, v2
    const-string v2, "requestDrawWakelock"
    invoke-static {v1, v2, v3}, Lde/robv/android/xposed/XposedHelpers;->findAndHookMethod(Ljava/lang/Class;Ljava/lang/String;[Ljava/lang/Object;)Lde/robv/android/xposed/XC_MethodHook$Unhook;
    const-string v1, "com.miui.aod.util.wakelock.WakeLock"
    invoke-virtual {v0, v1}, Ljava/lang/ClassLoader;->loadClass(Ljava/lang/String;)Ljava/lang/Class;
    move-result-object v1
    const/4 v2, 0x3
    new-array v3, v2, [Ljava/lang/Object;
    const/4 v2, 0x0
    const-class v4, Landroid/content/Context;
    aput-object v4, v3, v2
    const/4 v2, 0x1
    const-class v4, Ljava/lang/String;
    aput-object v4, v3, v2
    const/4 v2, 0x2
    new-instance v4, Lcom/magicporter/aodkeepon/AodKeepOnHook$4;
    invoke-direct {v4}, Lcom/magicporter/aodkeepon/AodKeepOnHook$4;-><init>()V
    aput-object v4, v3, v2
    const-string v2, "createDrawInner"
    invoke-static {v1, v2, v3}, Lde/robv/android/xposed/XposedHelpers;->findAndHookMethod(Ljava/lang/Class;Ljava/lang/String;[Ljava/lang/Object;)Lde/robv/android/xposed/XC_MethodHook$Unhook;
    const-string v1, "com.miui.aod.doze.DozeScreenState"
    invoke-virtual {v0, v1}, Ljava/lang/ClassLoader;->loadClass(Ljava/lang/String;)Ljava/lang/Class;
    move-result-object v1
    const/4 v2, 0x2
    new-array v3, v2, [Ljava/lang/Object;
    const/4 v2, 0x0
    sget-object v4, Ljava/lang/Integer;->TYPE:Ljava/lang/Class;
    aput-object v4, v3, v2
    const/4 v2, 0x1
    new-instance v4, Lcom/magicporter/aodkeepon/AodKeepOnHook$5;
    invoke-direct {v4}, Lcom/magicporter/aodkeepon/AodKeepOnHook$5;-><init>()V
    aput-object v4, v3, v2
    const-string v2, "applyScreenState"
    invoke-static {v1, v2, v3}, Lde/robv/android/xposed/XposedHelpers;->findAndHookMethod(Ljava/lang/Class;Ljava/lang/String;[Ljava/lang/Object;)Lde/robv/android/xposed/XC_MethodHook$Unhook;
    const-string v1, "com.miui.aod.DozeHost"
    invoke-virtual {v0, v1}, Ljava/lang/ClassLoader;->loadClass(Ljava/lang/String;)Ljava/lang/Class;
    move-result-object v1
    const/4 v2, 0x2
    new-array v3, v2, [Ljava/lang/Object;
    const/4 v2, 0x0
    const-class v4, Landroid/os/Bundle;
    aput-object v4, v3, v2
    const/4 v2, 0x1
    new-instance v4, Lcom/magicporter/aodkeepon/AodKeepOnHook$9;
    invoke-direct {v4}, Lcom/magicporter/aodkeepon/AodKeepOnHook$9;-><init>()V
    aput-object v4, v3, v2
    const-string v2, "updateClockTranslation"
    invoke-static {v1, v2, v3}, Lde/robv/android/xposed/XposedHelpers;->findAndHookMethod(Ljava/lang/Class;Ljava/lang/String;[Ljava/lang/Object;)Lde/robv/android/xposed/XC_MethodHook$Unhook;
    const-string v1, "com.miui.aod.util.AlarmTimeout"
    invoke-virtual {v0, v1}, Ljava/lang/ClassLoader;->loadClass(Ljava/lang/String;)Ljava/lang/Class;
    move-result-object v1
    const/4 v2, 0x3
    new-array v3, v2, [Ljava/lang/Object;
    const/4 v2, 0x0
    sget-object v4, Ljava/lang/Long;->TYPE:Ljava/lang/Class;
    aput-object v4, v3, v2
    const/4 v2, 0x1
    sget-object v4, Ljava/lang/Integer;->TYPE:Ljava/lang/Class;
    aput-object v4, v3, v2
    const/4 v2, 0x2
    new-instance v4, Lcom/magicporter/aodkeepon/AodKeepOnHook$15;
    invoke-direct {v4}, Lcom/magicporter/aodkeepon/AodKeepOnHook$15;-><init>()V
    aput-object v4, v3, v2
    const-string v2, "schedule"
    invoke-static {v1, v2, v3}, Lde/robv/android/xposed/XposedHelpers;->findAndHookMethod(Ljava/lang/Class;Ljava/lang/String;[Ljava/lang/Object;)Lde/robv/android/xposed/XC_MethodHook$Unhook;
    const/4 v0, 0x1
    sput-boolean v0, Lcom/magicporter/aodkeepon/AodKeepOnHook;->hostInstalled:Z
    const-string v0, "AODKeepOnTest"
    const-string v1, "host and lifecycle hooks installed"
    invoke-static {v0, v1}, Landroid/util/Log;->i(Ljava/lang/String;Ljava/lang/String;)I
    :try_end_0
    .catch Ljava/lang/Throwable; {:try_start_0 .. :try_end_0} :catch_0
    return-void
    :catch_0
    move-exception v0
    const-string v1, "AODKeepOnTest"
    invoke-virtual {v0}, Ljava/lang/Throwable;->toString()Ljava/lang/String;
    move-result-object v2
    invoke-static {v1, v2}, Landroid/util/Log;->e(Ljava/lang/String;Ljava/lang/String;)I
    return-void
.end method

.method public static installClock(Ljava/lang/ClassLoader;)V
    .registers 9
    :try_start_0
    const-string v0, "com.android.keyguard.clock.animation.allinone.AllInOneClockAnimation"
    const/4 v1, 0x6
    new-array v2, v1, [Ljava/lang/Object;
    const/4 v1, 0x0
    sget-object v3, Ljava/lang/Float;->TYPE:Ljava/lang/Class;
    aput-object v3, v2, v1
    const/4 v1, 0x1
    sget-object v3, Ljava/lang/Integer;->TYPE:Ljava/lang/Class;
    aput-object v3, v2, v1
    const/4 v1, 0x2
    aput-object v3, v2, v1
    const/4 v1, 0x3
    aput-object v3, v2, v1
    const/4 v1, 0x4
    sget-object v3, Ljava/lang/Float;->TYPE:Ljava/lang/Class;
    aput-object v3, v2, v1
    const/4 v1, 0x5
    new-instance v3, Lcom/magicporter/aodkeepon/AodKeepOnHook$7;
    invoke-direct {v3}, Lcom/magicporter/aodkeepon/AodKeepOnHook$7;-><init>()V
    aput-object v3, v2, v1
    const-string v1, "updateClockStyle"
    invoke-static {v0, p0, v1, v2}, Lde/robv/android/xposed/XposedHelpers;->findAndHookMethod(Ljava/lang/String;Ljava/lang/ClassLoader;Ljava/lang/String;[Ljava/lang/Object;)Lde/robv/android/xposed/XC_MethodHook$Unhook;
    const-string v0, "com.android.keyguard.clock.animation.allinone.ClockStyleParams"
    invoke-virtual {p0, v0}, Ljava/lang/ClassLoader;->loadClass(Ljava/lang/String;)Ljava/lang/Class;
    move-result-object v4
    const/4 v1, 0x3
    new-array v2, v1, [Ljava/lang/Object;
    const/4 v1, 0x0
    const-class v3, Ljava/lang/String;
    aput-object v3, v2, v1
    const/4 v1, 0x1
    aput-object v4, v2, v1
    const/4 v1, 0x2
    new-instance v3, Lcom/magicporter/aodkeepon/AodKeepOnHook$8;
    invoke-direct {v3}, Lcom/magicporter/aodkeepon/AodKeepOnHook$8;-><init>()V
    aput-object v3, v2, v1
    const-string v0, "com.android.keyguard.clock.animation.allinone.AllInOneClockAnimation"
    const-string v1, "fontAnimState"
    invoke-static {v0, p0, v1, v2}, Lde/robv/android/xposed/XposedHelpers;->findAndHookMethod(Ljava/lang/String;Ljava/lang/ClassLoader;Ljava/lang/String;[Ljava/lang/Object;)Lde/robv/android/xposed/XC_MethodHook$Unhook;
    :try_end_0
    .catch Ljava/lang/Throwable; {:try_start_0 .. :try_end_0} :catch_0
    return-void
    :catch_0
    move-exception v0
    return-void
.end method

.method public static isForceDisabled()Z
    .registers 3
    const-string v0, "persist.aod.no_force"
    const-string v1, "0"
    invoke-static {v0, v1}, Landroid/os/SystemProperties;->get(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;
    move-result-object v0
    const-string v1, "1"
    invoke-virtual {v0, v1}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z
    move-result v0
    return v0
.end method
