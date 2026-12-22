Unicode true
RequestExecutionLevel user
!include "MUI2.nsh"
!include "LogicLib.nsh"

!define TITLE "五行边境 试玩版"
!define APPKEY "Software\Microsoft\Windows\CurrentVersion\Uninstall\ElementalExpanseDemo"
Name "${TITLE}"
OutFile "${SETUP_OUT}"
InstallDir "$LOCALAPPDATA\Programs\ElementalExpanseDemo"
InstallDirRegKey HKCU "${APPKEY}" "InstallLocation"
SetCompressor /SOLID lzma
ShowInstDetails show
ShowUninstDetails show
BrandingText "五行边境"
!define MUI_ABORTWARNING
!define MUI_FINISHPAGE_RUN "$INSTDIR\ElementalExpanse.exe"
!define MUI_FINISHPAGE_RUN_TEXT "启动五行边境"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_DIRECTORY
!insertmacro MUI_PAGE_INSTFILES
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "SimpChinese"

Section
  SetShellVarContext current
  ${If} ${FileExists} "$INSTDIR\ElementalExpanse.exe"
  ${AndIfNot} ${FileExists} "$INSTDIR\UninstallDemo.exe"
    MessageBox MB_ICONSTOP "此目录已有其他版本的游戏。请选择新的安装目录。" /SD IDOK
    SetErrorLevel 2
    Abort
  ${EndIf}
  SetOutPath "$INSTDIR"
  File /oname=ElementalExpanse.exe "${GAME_EXE}"
  WriteUninstaller "$INSTDIR\UninstallDemo.exe"
  CreateDirectory "$SMPROGRAMS\${TITLE}"
  CreateShortcut "$SMPROGRAMS\${TITLE}\五行边境.lnk" "$INSTDIR\ElementalExpanse.exe"
  CreateShortcut "$SMPROGRAMS\${TITLE}\卸载试玩版.lnk" "$INSTDIR\UninstallDemo.exe"
  WriteRegStr HKCU "${APPKEY}" "DisplayName" "${TITLE}"
  WriteRegStr HKCU "${APPKEY}" "DisplayIcon" "$INSTDIR\ElementalExpanse.exe"
  WriteRegStr HKCU "${APPKEY}" "InstallLocation" "$INSTDIR"
  WriteRegStr HKCU "${APPKEY}" "UninstallString" '$\"$INSTDIR\UninstallDemo.exe$\"'
  WriteRegDWORD HKCU "${APPKEY}" "NoModify" 1
  WriteRegDWORD HKCU "${APPKEY}" "NoRepair" 1
SectionEnd

Section "Uninstall"
  SetShellVarContext current
  ClearErrors
  Delete "$INSTDIR\ElementalExpanse.exe"
  IfFileExists "$INSTDIR\ElementalExpanse.exe" 0 +4
    MessageBox MB_ICONSTOP "无法移除游戏程序。请先关闭游戏，再重新卸载。" /SD IDOK
    SetErrorLevel 2
    Abort
  Delete "$INSTDIR\UninstallDemo.exe"
  Delete "$SMPROGRAMS\${TITLE}\五行边境.lnk"
  Delete "$SMPROGRAMS\${TITLE}\卸载试玩版.lnk"
  RMDir "$SMPROGRAMS\${TITLE}"
  DeleteRegKey HKCU "${APPKEY}"
  RMDir "$INSTDIR"
SectionEnd
