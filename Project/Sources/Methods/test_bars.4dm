// Draws the same frames as the original's own test (rust/same_as_node.rs) and compares them with
// Tests/expected.json, made from bars.js by Tests/make-expected.js.
// User param: names separated by commas, or nothing for all 36.

var $param; $name; $text : Text
var $ignored : Real:=Get database parameter(User param value; $param)
var $bars : cs.Bars:=cs.Bars.new()
var $names : Collection:=($param="") ? $bars.names() : Split string($param; ",")
var $expected : Object:=JSON Parse(File("/PACKAGE/Tests/expected.json").getText())
var $terminal : cs.Terminal:=cs.Terminal.new(False)
var $lines : Collection
var $w; $i; $f; $failed : Integer
var $h : Real

For each ($name; $names)
	$lines:=[]
	For each ($w; [20; 21; 26; 31])
		For ($i; 0; 100)
			For each ($f; [0; 7; 33; 90])
				$lines.push($bars.bar($name; $i/100; $w; $f; 0))
			End for each 
		End for 
		For each ($h; [0.05; 0.16; 0.2; 0.32; 0.4; 0.47; 0.6; 0.9])
			For each ($f; [0; 5; 12])
				$lines.push($bars.bar($name; 1; $w; $f; $h))
			End for each 
		End for each 
	End for each 
	$text:=$lines.join("\n")
	If (Generate digest($text; SHA256 digest)=String($expected[$name]))
		$terminal.writeLine("ok   "+$name+" ("+String($lines.length)+" frames)")
	Else 
		$failed+=1
		Folder("/PACKAGE/Logs").create()
		File("/PACKAGE/Logs/"+$name+".txt").setText($text; "UTF-8-no-bom"; Document with LF)
		$terminal.writeLine("FAIL "+$name+", frames written to Logs/"+$name+".txt")
	End if 
End for each 

$terminal.writeLine(($failed=0) ? "ALL OK" : (String($failed)+" FAILED"))
