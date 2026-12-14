on run
  launchStudio("start")
end run
on launchStudio(mode)
  set launcher to POSIX path of (path to resource "launcher.sh")
  try
    do shell script quoted form of launcher & " " & mode
  on error messageText
    display alert "ModelMorphosis" message messageText
  end try
end launchStudio
