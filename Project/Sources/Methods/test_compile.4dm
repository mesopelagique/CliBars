// Syntax check of the whole project

var $terminal : cs.Terminal:=cs.Terminal.new(False)
var $status : Object:=Compile project({targets: []})
var $error : Object
For each ($error; $status.errors)
	$terminal.writeLine(String($error.isError ? "error" : "warning")+" "+String($error.code.path)+":"+String($error.line)+" "+$error.message)
End for each 
$terminal.writeLine($status.success ? "COMPILE OK" : "COMPILE FAILED")
