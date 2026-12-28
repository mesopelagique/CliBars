// Watch the bars move. Started by run.sh, which passes:
// {"name": "", "seconds": 12, "columns": 80, "rows": 24, "tty": true}
// name: "" = the 24 bars, "tqdm" = the 12 tqdm bars, "track" = a bar around a loop, or the name of one bar

var $param : Text
var $ignored : Real:=Get database parameter(User param value; $param)
var $options : Object:=($param="") ? {} : JSON Parse($param)
var $name : Text:=String($options.name)
var $seconds : Real:=($options.seconds#Null) ? $options.seconds : 12
var $columns : Integer:=($options.columns#Null) ? $options.columns : 80
var $rows : Integer:=($options.rows#Null) ? $options.rows : 24

var $terminal : cs.Terminal:=cs.Terminal.new(($options.tty#Null) ? $options.tty : True)
var $bars : cs.Bars:=cs.Bars.new()

If ($name="track")
	cs.ProgressBar.new("hearts"; {terminal: $terminal}).track([].resize(40; 0); Formula(DELAY PROCESS(Current process; 4)))
	$terminal.writeLine("done")
	return 
End if 

var $names : Collection
Case of 
	: ($name="")
		$names:=$bars.styles
	: ($name="tqdm")
		$names:=OB Keys($bars.tqdm)
	: ($bars.exists($name))
		$names:=[$name]
	Else 
		$terminal.writeLine("No bar called \""+$name+"\". Try one of these: "+$bars.names().join(", "))
		return 
End case 

// side by side if it fits, otherwise as many as the window is tall
var $two : Boolean:=($names.length>12) & ($columns>=85)
var $height : Integer:=$two ? 12 : $names.length
If ($terminal.interactive & ($height>($rows-2)))
	$height:=($rows>3) ? ($rows-2) : 1
End if 

var $demo : Object:={}
var $n : Text
For each ($n; $names)
	$demo[$n]:=cs.ProgressBar.new($n; {terminal: $terminal})
End for each 

var $esc : Text:=Char(27)
var $t0 : Integer:=Milliseconds
var $t; $u; $p; $h : Real
var $frame; $line : Text
var $i; $index : Integer
var $first : Boolean:=True

If ($terminal.interactive)
	$terminal.hideCursor()
End if 

Repeat 
	$t:=(Milliseconds-$t0)/1000
	$frame:=$first ? "" : ($esc+"["+String($height)+"A\r")
	For ($i; 0; $height-1)
		$line:=""
		For ($index; $i; $two ? ($i+12) : $i; 12)
			$n:=$names[$index]
			// each one starts somewhere else and takes 4, 6 or 12 seconds, like the original demo
			$u:=($t/Choose($index%3; 12; 6; 4))+($index*0.37)
			$u-=Int($u)
			$p:=($u<0.86) ? ($u/0.86) : 1
			$h:=($u>0.86) ? (($u-0.86)/0.14) : 0
			$line+=(($line="") ? "" : "    ")+$n+(" "*(9-Length($n)))+$demo[$n].text($p; Int($t*30); $h)
		End for 
		$frame+=$line+($terminal.interactive ? ($esc+"[K") : "")+"\n"
	End for 
	$terminal.write($frame)  // the whole frame at once, so it doesn't flicker
	$first:=False
	If ($terminal.interactive)
		DELAY PROCESS(Current process; 2)  // 2 ticks = 30 frames a second
	End if 
Until (Not($terminal.interactive) | ($t>=$seconds))

If ($terminal.interactive)
	$terminal.showCursor()
End if 
