ObjC.import("Foundation")

const app = Application.currentApplication()
app.includeStandardAdditions = true

function run() {
  const bundle = ObjC.unwrap($.NSBundle.mainBundle.bundlePath)
  const launcher = `${bundle}/Contents/Resources/launcher.sh`
  const quoted = "'" + launcher.replaceAll("'", "'\\''") + "'"
  app.doShellScript(`/bin/sh ${quoted} start`)
}
