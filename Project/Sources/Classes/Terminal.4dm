// Writes to the terminal through LOG EVENT, which adds no newline and flushes on every call.
// 4D cannot tell whether stdout is a terminal, so the caller says so (run.sh does).

property interactive : Boolean

Class constructor($interactive : Boolean)
	This.interactive:=(Count parameters=0) ? True : $interactive
	
Function write($text : Text)
	LOG EVENT(Into system standard outputs; $text; Information message)
	
Function writeLine($text : Text)
	This.write($text+"\n")
	
Function hideCursor()
	This.write(Char(27)+"[?25l")
	
Function showCursor()
	This.write(Char(27)+"[?25h")
	
	// redraws the current line
Function rewriteLine($text : Text)
	This.write("\r"+Char(27)+"[2K"+$text)
