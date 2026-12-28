// A progress bar on one line of the terminal.
//
//   cs.ProgressBar.new("hearts").track($files; Formula(upload($1)))
//
//   $bar:=cs.ProgressBar.new("water"; {width: 40})
//   $bar.start()
//   $bar.update(0.5)
//   $bar.finish()

property style : Text
property width : Integer
property terminal : cs.Terminal
property _bars : cs.Bars

	// $options: {width: 26; terminal: cs.Terminal}
Class constructor($style : Text; $options : Object)
	This.style:=($style="") ? "classic" : $style
	This.width:=($options.width#Null) ? $options.width : 26
	This.terminal:=($options.terminal#Null) ? $options.terminal : cs.Terminal.new()
	This._bars:=cs.Bars.new()
	If (Not(This._bars.exists(This.style)))
		throw({errCode: 1; message: "No bar called \""+This.style+"\". Try one of these: "+This._bars.names().join(", ")})
	End if 
	
Function start()
	If (This.terminal.interactive)
		This.terminal.hideCursor()
	End if 
	This.update(0)
	
	// $p from 0 to 1. Draws nothing when the output is not a terminal
Function update($p : Real)
	If (This.terminal.interactive)
		This.terminal.rewriteLine(This.text($p; Int(Milliseconds/1000*30); 0))
	End if 
	
Function finish()
	If (This.terminal.interactive)
		This.terminal.write("\n")
		This.terminal.showCursor()
	End if 
	
	// the bar and its percent, without printing it
Function text($p : Real; $f : Integer; $h : Real) : Text
	var $percent : Text:=String(Int(($p*100)+0.000000001))+"%"
	return This._bars.bar(This.style; $p; This.width; $f; $h)+" "+((" "*(4-Length($percent)))+$percent)
	
	// calls $work with each item, and draws the bar while it goes
Function track($items : Collection; $work : 4D.Function)
	var $item : Variant
	var $done : Integer:=0
	This.start()
	Try
		For each ($item; $items)
			$work.call(Null; $item)
			$done+=1
			This.update($done/$items.length)
		End for each 
	Catch
		This.finish()  // give the cursor back before passing the error on
		throw(Last errors.first())
	End try
	If ($items.length=0)
		This.update(1)
	End if 
	This.finish()
