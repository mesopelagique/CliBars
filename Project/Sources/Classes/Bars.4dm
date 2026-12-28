// Port of bars.js from https://github.com/benjilx/cli-kit
// Copyright (c) 2026 Ben Gordon (Benji, @benjix). MIT license.
//
// Every bar is a function ($p; $w; $f; $h) that returns pieces of text: [text; tone]
//   tone: 1 = bright, 0 = dim, "red" = red
//   $p = 0 to 1, $w = width in characters, $f = tick going up 30 times a second, $h = 0 to 1 after reaching 100%
//
// 4D pitfalls: operators run strictly left to right, and assigning a Real to an Integer rounds it (hence the Int calls).

property styles : Collection
property tqdm : Object
property _ranks : Object

Class constructor
	This.styles:=["smooth"; "fade"; "water"; "bricks"; "snake"; "train"; "domino"; "zip"; "mow"; "lights"; "fuse"; "almost"; \
		"pacman"; "classic"; "pong"; "decode"; "fish"; "hearts"; "barcode"; "battery"; "disco"; "bowling"; "popcorn"; "volume"]
	
	// first character = empty, last = full, between = steps of the leading edge
	This.tqdm:={\
		eighths: " ▏▎▍▌▋▊▉█"; arrow: " >="; pies: "○◔◑◕●"; shade: " ░▒▓█"; tiles: "▱▰"; bubbles: " .oO@"; \
		braille: " ⠁⠃⠇⡇⣇⣧⣷⣿"; lines: "-=≡"; stars: "☆★"; rise: " ▁▂▃▄▅▆▇█"; dots: "·•●"; sticks: "_/|"}
	
	This._ranks:={}
	
	//mark:- Public
	
Function names() : Collection
	return This.styles.concat(OB Keys(This.tqdm))
	
Function exists($name : Text) : Boolean
	return This.names().includes($name)
	
	// the pieces of one bar
Function pieces($name : Text; $p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	$p:=($p<0) ? 0 : (($p>1) ? 1 : $p)
	Case of 
		: (This.styles.includes($name))
			return This[$name].call(This; $p; $w; $f; $h)
		: (This.tqdm[$name]#Null)
			return This._tqdm(This.tqdm[$name]; $p; $w)
	End case 
	throw({errCode: 1; message: "No bar called \""+$name+"\". Try one of these: "+This.names().join(", ")})
	
	// one bar as a string with ANSI colors, ready to print
Function bar($name : Text; $p : Real; $w : Integer; $f : Integer; $h : Real) : Text
	var $esc : Text:=Char(27)
	var $out : Text:=""
	var $piece : Collection
	For each ($piece; This.pieces($name; $p; $w; $f; $h))
		Case of 
			: (Length($piece[0])=0)
				// nothing to draw
			: (Value type($piece[1])=Is text)
				$out+=$esc+"[31m"+$piece[0]+$esc+"[39m"
			: ($piece[1]=0)
				$out+=$esc+"[2m"+$piece[0]+$esc+"[22m"
			Else 
				$out+=$piece[0]
		End case 
	End for each 
	return $out
	
	//mark:- Helpers
	
Function _rep($s : Text; $n : Integer) : Text
	return ($n>0) ? ($s*$n) : ""
	
Function _min($a : Real; $b : Real) : Real
	return ($a<$b) ? $a : $b
	
Function _pad($s : Text; $w : Integer; $with : Text) : Text
	return $s+This._rep($with; $w-Length($s))
	
	// 0-based character
Function _at($s : Text; $i : Integer) : Text
	return Substring($s; $i+1; 1)
	
Function _round($x : Real) : Integer
	// Int(15.9999999999999) is 16 in 4D, and comparing reals ignores differences under 0.000001,
	// so magnify the difference to get a true floor
	var $n : Integer:=Int($x+0.5)
	return ((($n-($x+0.5))*1000000000000)>0) ? ($n-1) : $n
	
	// the same input always gives the same number from 0 to 1, so nothing flickers
Function _hash($a : Real; $b : Real) : Real
	var $s : Real:=Sin(($a*127.1)+($b*311.7))*43758.5453
	return $s-Int($s)
	
	// tqdm's own rule for drawing a bar
Function _tqdm($set : Text; $p : Real; $w : Integer) : Collection
	var $ns : Integer:=Length($set)-1
	var $v : Integer:=Int($p*$w*$ns)
	var $full : Integer:=$v\$ns
	var $part : Integer:=$v%$ns
	If ($full>=$w)
		return [[This._rep(This._at($set; $ns); $w); 1]]
	End if 
	return [\
		[This._rep(This._at($set; $ns); $full)+(($part>0) ? This._at($set; $part) : ""); 1]; \
		[This._rep(This._at($set; 0); $w-$full-(($part>0) ? 1 : 0)); 0]]
	
	//mark:- Set one
	
	// eighths of a block, so it never jumps a whole character
Function smooth($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $n : Integer:=This._round($p*$w*8)
	var $full : Integer:=$n\8
	var $part : Integer:=$n%8
	return [\
		[This._rep("█"; $full)+(($part>0) ? This._at(" ▏▎▍▌▋▊▉"; $part) : ""); 1]; \
		[This._rep("·"; $w-$full-(($part>0) ? 1 : 0)); 0]]
	
	// a soft front edge
Function fade($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Real:=$p*($w+3)
	var $s : Text:=""
	var $d : Real
	var $i : Integer
	For ($i; 0; $w-1)
		$d:=$x-$i
		Case of 
			: (($d>=4) | ($p>=1))
				$s+="█"
			: ($d>=3)
				$s+="▓"
			: ($d>=2)
				$s+="▒"
			: ($d>=1)
				$s+="░"
			Else 
				break
		End case 
	End for 
	return [[$s; 1]; [This._rep("·"; $w-Length($s)); 0]]
	
	// fills from the bottom, and settles as it gets there
Function water($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $s : Text:=""
	var $a : Real:=1.7*This._min($p*5; 1)*This._min((1-$p)*4; 1)
	var $v : Real
	var $i; $level : Integer
	For ($i; 0; $w-1)
		$v:=($p*7)+1+($a*Sin(($i*0.62)-($f*Pi*2/40)))+($a*0.5*Sin(($i*0.29)+($f*Pi*2/60)))
		$level:=This._round($v)-1
		$s+=This._at("▁▂▃▄▅▆▇█"; ($level<0) ? 0 : (($level>7) ? 7 : $level))
	End for 
	return [[$s; 1]]
	
	// bricks slide in from the right and stack up
Function bricks($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $n : Integer:=$w\2
	var $q : Real:=$p*$n
	var $k : Integer:=Int($q)
	var $from : Integer:=(2*$n)-2
	var $ease : Real:=This._min(($q-$k)*1.25; 1)
	var $at : Integer:=This._round($from+(((2*$k)-$from)*($ease*$ease)))
	var $s : Text:=This._rep("█▌"; $k)
	If ($k<$n)
		$s+=This._rep(" "; $at-(2*$k))+"█▌"
	End if 
	return [[This._pad(Substring($s; 1; $w); $w; " "); 1]]
	
	// eats its way across and gets longer
Function snake($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Integer:=This._min(Int($p*$w); $w-1)
	var $s : Text:=""
	var $food : Text:=""
	var $i : Integer
	For ($i; 0; $x-1)
		$s+=((($i+($f\9))%2)=1) ? "~" : "-"
	End for 
	For ($i; $x+1; $w-1)
		$food+=(($i%3)=2) ? "•" : " "
	End for 
	return [[$s+"@"; 1]; [$food; 0]]
	
	// one more carriage every few percent
Function train($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Integer:=This._round($p*$w)
	var $t : Text:=This._rep(((($f\9)%2)=1) ? "[oo]-" : "[••]-"; ($w\5)+1)+"[##>"
	return [[Substring($t; Length($t)-$x+1); 1]; [This._rep("─"; $w-$x); 0]]
	
	// each one knocks over the next
Function domino($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Integer:=Int($p*($w+2))
	var $d : Integer:=($x>2) ? ($x-2) : 0
	var $l : Integer:=(($x<$w) ? $x : $w)-$d
	return [[This._rep("▁"; $d)+This._rep("/"; $l); 1]; [This._rep("|"; $w-$d-$l); 0]]
	
	// teeth meet behind the slider
Function zip($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Integer:=Int($p*$w)
	return [[This._rep("╪"; $x)+(($x<$w) ? "◆" : ""); 1]; [This._rep(":"; $w-$x-1); 0]]
	
	// cuts the grass
Function mow($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Integer:=Int($p*$w)
	var $body : Text:=($x<4) ? Substring("\\o=o"; 5-$x) : "\\o=o"
	var $n : Integer:=$x-Length($body)
	var $s : Text:=This._rep("."; $n-1)
	If ($n>0)
		$s+=(($p<1) & ((($f\4)%2)=1)) ? "'" : "."
	End if 
	return [[$s+(($p>=1) ? "...." : $body); 1]; [This._rep("\""; $w-$x); 0]]
	
	// a string of lights that twinkles once they're all on
Function lights($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $out : Collection:=[]
	var $n : Integer:=$w\2
	var $on : Integer:=Int(($p*$n)+0.000000001)
	var $i : Integer
	For ($i; 0; $n-1)
		$out.push(["─"; 0])
		If ($i<$on)
			$out.push([(($h>0) & ((($i+($f\4))%3)=0)) ? "○" : "●"; 1])
		Else 
			$out.push(["○"; 0])
		End if 
	End for 
	If (($w%2)=1)
		$out.push([" "; 0])
	End if 
	return $out
	
	// burns down to the end
Function fuse($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	If ($p>=1)
		var $m : Text
		Case of 
			: ($h<0.18)
				$m:="*"
			: ($h<0.34)
				$m:="* *"
			: ($h<0.5)
				$m:="*  ·  *"
			Else 
				$m:="*  · boom ·  *"
		End case 
		var $a : Integer:=($w-Length($m))\2
		return [[This._rep(" "; $a)+$m+This._rep(" "; $w-$a-Length($m)); 1]]
	End if 
	var $x : Integer:=Int($p*($w-1))
	return [[This._rep(" "; $x); 1]; [This._at("*+x+"; ($f\2)%4); 1]; [This._rep("─"; $w-$x-2); 0]; ["●"; 1]]
	
	// types what every progress bar means
Function almost($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Integer:=This._round($p*$w)
	var $s : Text:=Substring(This._pad("i said i was almost there."; $w; " "); 1; $x)
	If ($x<$w)
		return [[$s+"█"; 1]; [This._rep("·"; $w-$x-1); 0]]
	End if 
	return [[$s; 1]]
	
	//mark:- Set two
	
	// eats the dots
Function pacman($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	If ($p>=1)
		return [[This._rep("-"; $w-1); 0]; ["C"; 1]]
	End if 
	var $x : Integer:=This._min(Int($p*$w); $w-1)
	var $r : Text:=""
	var $i : Integer
	For ($i; $x+1; $w-1)
		$r+=(($i%3)=1) ? "•" : " "
	End for 
	return [[This._rep("-"; $x); 0]; [((($f\4)%2)=1) ? "C" : "c"; 1]; [$r; 1]]
	
	// the one everybody knows
Function classic($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Integer:=This._round($p*($w-2))
	return [["["+This._rep("#"; $x); 1]; [This._rep("-"; $w-2-$x); 0]; ["]"; 1]]
	
	// the ball gets less and less room
Function pong($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Integer:=Int($p*($w-1))
	var $room : Integer:=$w-1-$x
	If ($room<1)
		return [[This._rep("█"; $w-1)+"|"; 1]]
	End if 
	var $span : Integer:=($room>2) ? ($room-1) : 1
	var $q : Real:=$f*0.55
	$q-=Int($q/(2*$span))*(2*$span)  // Mod only works on integers
	var $b : Integer:=This._round(($q<$span) ? $q : ((2*$span)-$q))
	$b:=($b>($room-1)) ? ($room-1) : $b
	return [[This._rep("█"; $x)+This._rep(" "; $b)+"o"+This._rep(" "; $room-1-$b)+"|"; 1]]
	
	// noise turns into words
Function decode($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $m : Text:=This._pad("worth every second of it.."; $w; ".")
	var $x : Integer:=Int($p*$w)
	var $b : Text:=""
	var $i : Integer
	For ($i; $x; $w-1)
		$b+=This._at("#%&$?!/<>*+="; Int(This._hash($i; $f\2)*12))
	End for 
	return [[Substring($m; 1; $x); 1]; [$b; 0]]
	
	// swims across
Function fish($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $m : Text:=((($f\8)%2)=1) ? "><(((º>" : ">-(((º>"
	var $x : Integer:=This._round($p*$w)
	var $body : Text:=($x<7) ? Substring($m; 8-$x) : $m
	var $n : Integer:=$x-Length($body)
	var $a : Text:=""
	var $b : Text:=""
	var $ch : Text
	var $i : Integer
	For ($i; 0; $w-1)
		$ch:=((($i+($f\4))%6)<3) ? "~" : "-"
		Case of 
			: ($i<$n)
				$a+=$ch
			: ($i>=$x)
				$b+=$ch
		End case 
	End for 
	return [[$a; 0]; [$body; 1]; [$b; 0]]
	
	// lives in a video game
Function hearts($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $all : Integer:=$w\2
	var $n : Integer:=Int(($p*$all)+0.000001)
	return [[This._rep("♥ "; $n); 1]; [This._rep("♡ "; $all-$n)+This._rep(" "; $w%2); 0]]
	
	// prints, then gets scanned
Function barcode($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Integer:=Int($p*$w)
	var $at : Integer:=(($h>0.1) & ($h<0.75)) ? Int(($h-0.1)/0.65*$w) : -1
	var $out : Collection:=[]
	var $i : Integer
	For ($i; 0; $w-1)
		Case of 
			: ($i=$at)
				$out.push(["│"; "red"])
			: ($i<$x)
				$out.push([This._at("▌▏█▌▎▌▏██▌▏▎█▌▌▏█▎▌██▏▌▎█▌"; $i%26); 1])
			Else 
				$out.push(["·"; 0])
		End case 
	End for 
	return $out
	
	// the cell that is charging blinks
Function battery($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $cells : Integer:=($w-2)\3
	var $n : Integer:=Int(($p*$cells)+0.000001)
	var $out : Collection:=[["["; 1]]
	var $on : Boolean
	var $i : Integer
	For ($i; 0; $cells-1)
		$on:=($i<$n) | (($i=$n) & ((($f\8)%2)=1))
		$out.push([($on ? "██" : "░░"); ($on ? 1 : 0)])
		If ($i<($cells-1))
			$out.push([" "; 0])
		End if 
	End for 
	$out.push(["]▪"; 1])
	$out.push([This._rep(" "; $w-($cells*3)-2); 0])
	return $out
	
	// dances until it is done
Function disco($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Integer:=This._round($p*$w)
	var $a : Text:=""
	var $v : Real
	var $i; $level : Integer
	For ($i; 0; $x-1)
		$v:=(Sin(($f*Pi*2/20)+($i*1.9))+Sin(($f*Pi*2/30)+($i*0.8))+2)/4
		$level:=Int($v*8)
		$a+=This._at("▁▂▃▄▅▆▇█"; ($level>7) ? 7 : $level)
	End for 
	return [[$a; 1]; [This._rep("▁"; $w-$x); 0]]
	
	// a strike every time
Function bowling($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $lane : Integer:=$w-5
	If ($p>=1)
		If ($h<0.45)
			return [[This._rep("_"; $lane); 0]; [($h<0.15) ? "\\/i\\/" : (($h<0.3) ? "_\\_/_" : "_____"); 1]]
		End if 
		var $a : Integer:=($w-9)\2
		return [[This._rep("_"; $a); 0]; [" strike! "; 1]; [This._rep("_"; $w-9-$a); 0]]
	End if 
	var $x : Integer:=This._min(Int($p*$lane); $lane-1)
	return [[This._rep("_"; $x); 0]; ["●"; 1]; [This._rep("_"; $lane-$x-1); 0]; ["iiiii"; 1]]
	
	// kernels pop in no particular order
Function popcorn($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $n : Integer:=Int(($p*$w)+0.000001)
	var $out : Collection:=[]
	var $rank; $i : Integer
	var $ranks : Collection:=This._popOrder($w)
	For ($i; 0; $w-1)
		$rank:=$ranks[$i]
		Case of 
			: ($rank>=$n)
				$out.push(["."; 0])
			: (($p<1) & ($rank=($n-1)))
				$out.push(["*"; 1])
			Else 
				$out.push([(This._hash($i; 9)>0.5) ? "O" : "o"; 1])
		End case 
	End for 
	return $out
	
	// when each kernel pops; computed once per width
Function _popOrder($w : Integer) : Collection
	var $key : Text:=String($w)
	If (This._ranks[$key]=Null)
		var $kernels : Collection:=[]
		var $i : Integer
		For ($i; 0; $w-1)
			$kernels.push({at: $i; order: This._hash($i; 4)})
		End for 
		var $ranks : Collection:=[].resize($w; 0)
		var $kernel : Object
		$i:=0
		For each ($kernel; $kernels.orderBy("order asc"))
			$ranks[$kernel.at]:=$i
			$i+=1
		End for each 
		This._ranks[$key]:=$ranks
	End if 
	return This._ranks[$key]
	
	// louder and louder
Function volume($p : Real; $w : Integer; $f : Integer; $h : Real) : Collection
	var $x : Integer:=This._round($p*$w)
	var $s : Text:=""
	var $i : Integer
	For ($i; 0; $w-1)
		$s+=This._at("▁▂▃▄▅▆▇█"; Int($i/$w*8))
	End for 
	return [[Substring($s; 1; $x); 1]; [Substring($s; $x+1); 0]]
