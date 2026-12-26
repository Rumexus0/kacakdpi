' KacakDPI Hidden Launcher - No CMD window flash
Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("Shell.Application")
base = fso.GetParentFolderName(WScript.ScriptFullName)
gui = fso.BuildPath(base, "KacakDPI_GUI.ps1")
args = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & gui & """"
sh.ShellExecute "powershell.exe", args, base, "runas", 0
