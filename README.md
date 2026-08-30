# snip-to-path

Windows Snipping Tool이 캡처를 저장할 때 클립보드의 이미지를 그대로 유지하면서 저장된 파일 경로를 텍스트로 함께 올리는 백그라운드 도구입니다. Adds the saved file path to the clipboard alongside the image when the Windows Snipping Tool saves a capture.

터미널에서 Ctrl+V를 누르면 경로가 붙습니다. 이미지를 받는 앱에서는 이미지가 붙습니다. 캡처 이미지를 파일 경로로 전달해야 하는 Claude 세션 같은 워크플로에서 캡처 직후에 경로를 붙여 넣을 수 있습니다.

## 동작 방식

Win+Shift+S 캡처는 이미지를 클립보드에 놓고, Windows 11 Snipping Tool은 PNG 파일을 `Pictures\Screenshots` 폴더에 저장합니다. snip-to-path는 이 폴더를 감시합니다.

새 PNG가 저장되면 클립보드의 이미지 포맷을 보존한 상태로 파일 경로 텍스트와 FileDropList를 클립보드에 병합합니다. FileDropList는 파일 목록을 담는 클립보드 형식으로, 파일 붙여 넣기를 지원하는 앱에서는 경로 대신 파일이 붙습니다. 캡처 도구가 클립보드를 늦게 덮어 쓰는 경우 경로를 다시 병합합니다. 자신은 어떤 파일도 만들지 않으며, 캡처 파일과 이미지도 수정하지 않습니다.

## 요구 사항

- Windows 10 또는 11
- Windows PowerShell 5.1 이상(기본 탑재)
- 캡처가 `Pictures\Screenshots` 폴더에 자동으로 저장되는 환경. Windows 11 Snipping Tool의 기본 동작입니다. Windows 10의 Win+Shift+S는 캡처를 파일로 저장하지 않으므로 이 도구가 동작하지 않습니다.

## 설치와 실행

수동 실행:

```
powershell.exe -NoProfile -Sta -WindowStyle Hidden -File snip-to-path.ps1
```

로그인 시 자동 시작 등록과 즉시 실행:

```
powershell.exe -NoProfile -ExecutionPolicy Bypass -File install.ps1
```

자동 시작 등록은 HKCU의 Run 키를 사용하므로 관리자 권한이 필요하지 않습니다. 해제와 실행 중인 프로세스 종료는 uninstall.ps1이 합니다:

```
powershell.exe -NoProfile -ExecutionPolicy Bypass -File uninstall.ps1
```

`-Sta` 옵션은 클립보드 접근이 STA 스레드에서만 동작하기 때문에 필요합니다.

## 로그

동작 기록은 `%LOCALAPPDATA%\SnipToPath\log.txt`에 쌓입니다. 문제를 진단할 때 이 로그를 확인합니다.
