Unicode true
!include MUI2.nsh
!include WinVer.nsh
Name "Snowlit"
OutFile "${Output}"
InstallDir "$LOCALAPPDATA\Programs\Snowlit"
RequestExecutionLevel user
SetCompressor /SOLID lzma
!define MUI_ICON "Snowlit.ico"
!define MUI_UNICON "Snowlit.ico"
!define Key "Software\Microsoft\Windows\CurrentVersion\Uninstall\Snowlit"
!insertmacro MUI_PAGE_WELCOME
!insertmacro MUI_PAGE_INSTFILES
!define MUI_FINISHPAGE_RUN "$INSTDIR\Snowlit.exe"
!insertmacro MUI_PAGE_FINISH
!insertmacro MUI_UNPAGE_CONFIRM
!insertmacro MUI_UNPAGE_INSTFILES
!insertmacro MUI_LANGUAGE "SimpChinese"
!insertmacro MUI_LANGUAGE "English"
VIProductVersion "1.7.1.0"
VIAddVersionKey "ProductName" "Snowlit"
VIAddVersionKey "FileDescription" "Snowlit Setup"
VIAddVersionKey "FileVersion" "1.7.1"
VIAddVersionKey "LegalCopyright" "Snowlit contributors (MIT), see LICENSE.txt"
Function .onInit
  ${IfNot} ${AtLeastWin10}
    MessageBox MB_OK "Snowlit requires Windows 10 or later." /SD IDOK
    Abort
  ${EndIf}
  ReadRegDWORD $0 HKLM "SOFTWARE\Microsoft\NET Framework Setup\NDP\v4\Full" "Release"
  ${If} $0 < 394802
    MessageBox MB_OK "Snowlit requires .NET Framework 4.6.2 or later." /SD IDOK
    Abort
  ${EndIf}
FunctionEnd
Section
  SetOutPath "$INSTDIR"
  File /r "${Stage}\*"
  WriteUninstaller "$INSTDIR\Uninstall.exe"
  CreateShortcut "$SMPROGRAMS\Snowlit.lnk" "$INSTDIR\Snowlit.exe"
  CreateShortcut "$DESKTOP\Snowlit.lnk" "$INSTDIR\Snowlit.exe"
  WriteRegStr HKCU "${Key}" "DisplayName" "Snowlit"
  WriteRegStr HKCU "${Key}" "DisplayVersion" "1.7.1"
  WriteRegStr HKCU "${Key}" "DisplayIcon" "$INSTDIR\Snowlit.exe"
  WriteRegStr HKCU "${Key}" "UninstallString" '"$INSTDIR\Uninstall.exe"'
SectionEnd
Section "Uninstall"
  Delete "$DESKTOP\Snowlit.lnk"
  Delete "$SMPROGRAMS\Snowlit.lnk"
  Delete "$INSTDIR\Snowlit.exe"
  Delete "$INSTDIR\Snowlit.ico"
  Delete "$INSTDIR\screensaver_bg.jpg"
  Delete "$INSTDIR\LICENSE.txt"
  Delete "$INSTDIR\NOTICE.md"
  Delete "$INSTDIR\Uninstall.exe"
  Delete "$INSTDIR\Art\objects.png"
  Delete "$INSTDIR\Art\santa.png"
  Delete "$INSTDIR\Art\winter.png"
  Delete "$INSTDIR\effects\santa-0.wav"
  Delete "$INSTDIR\effects\santa-1.wav"
  Delete "$INSTDIR\effects\santa-2.wav"
  Delete "$INSTDIR\effects\santa-3.wav"
  Delete "$INSTDIR\effects\santa-4.wav"
  Delete "$INSTDIR\effects\santa-5.wav"
  Delete "$INSTDIR\effects\santa-6.wav"
  Delete "$INSTDIR\Music\Dance Of The Sugar Plum Fairies.mp3"
  Delete "$INSTDIR\Music\Deck the Halls B.mp3"
  Delete "$INSTDIR\Music\Jingle Bells.mp3"
  Delete "$INSTDIR\Music\Silent Night.mp3"
  Delete "$INSTDIR\Music\We Wish You.mp3"
  RMDir "$INSTDIR\Art"
  RMDir "$INSTDIR\effects"
  RMDir "$INSTDIR\Music"
  RMDir "$INSTDIR"
  DeleteRegKey HKCU "${Key}"
SectionEnd
