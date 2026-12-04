package PlayerStatus_fla
{
   import flash.display.MovieClip;
   import flash.display.Shape;
   import flash.events.Event;
   import flash.text.TextField;
   import flash.text.TextFormat;

   // Next Level Echoes mod: adds a "Required" row under "Blood Echoes" on the
   // Player Status screen showing the echoes needed to buy the next level.
   // The game fills the Level/Soul rows from native code; this script reads
   // them every frame and fills in the extra "NextLevel" row (a copy of the
   // Soul row added to the Status sprite by build.sh).
   [SWF(width="1920",height="1080",backgroundColor="#666666",frameRate="30")]
   public dynamic class MainTimeline extends MovieClip
   {

      public var StatusBar:MovieClip;

      public var StatusTop:MovieClip;

      // The row's label field. build.sh names it after menu text id 10202 ("Required"),
      // so the game fills it in the current language like the screen title.
      private static const LABEL_FIELD:String = "StaticText_10202";

      // Placeholder text the label field holds until something writes to it.
      private static const LABEL_PLACEHOLDER:String = "\u30d1\u30e9\u30e1\u30fc\u30bf\u540d\u79f0"; // パラメータ名称

      // Fallback if the game has not filled the label after this many frames.
      private static const FALLBACK_LABEL:String = "Required";

      private static const LABEL_WAIT_FRAMES:int = 15;

      private static const MAX_LEVEL:int = 544;

      // Cost to reach levels 5..12 (index = target level). Levels 13+ use the formula.
      private static const LOW_COSTS:Array = [0,0,0,0,0,724,741,758,775,793,811,829,847];

      // Size of one icon in the menu icon sheet; the Blood Echoes icon is its top-left tile.
      private static const ICON_SIZE:Number = 32;

      private var lastLevelText:String = null;

      private var labelDone:Boolean = false;

      private var labelFrames:int = 0;

      private var iconMask:Shape = null;

      public function MainTimeline()
      {
         super();
         addFrameScript(0,this.frame1,10,this.frame11,18,this.frame19);
         addEventListener(Event.ENTER_FRAME,this.nleTick);
      }

      internal function frame1() : *
      {
         stop();
      }

      internal function frame11() : *
      {
         gotoAndStop("Loop");
      }

      internal function frame19() : *
      {
         stop();
      }

      // Echoes needed to go from `level` to `level + 1`; -1 if not applicable.
      public static function nleCost(level:int) : Number
      {
         var x:int = level + 1;
         if(level < 4 || level >= MAX_LEVEL)
         {
            return -1;
         }
         if(x <= 12)
         {
            return LOW_COSTS[x];
         }
         // round(0.02x^3 + 3.06x^2 + 105.6x - 895), in exact integer hundredths
         var n:Number = 2 * x * x * x + 306 * x * x + 10560 * x - 89500;
         return Math.floor((n + 50) / 100);
      }

      private static function parseDigits(s:String) : int
      {
         var v:int = 0;
         var found:Boolean = false;
         var i:int = 0;
         var c:int = 0;
         if(s == null)
         {
            return -1;
         }
         while(i < s.length)
         {
            c = s.charCodeAt(i);
            if(c >= 48 && c <= 57)
            {
               v = v * 10 + (c - 48);
               found = true;
            }
            i++;
         }
         return found ? v : -1;
      }

      private static function rowText(row:MovieClip, field:String) : String
      {
         var tf:TextField = null;
         if(row == null)
         {
            return "";
         }
         tf = row.getChildByName(field) as TextField;
         return tf != null ? tf.text : "";
      }

      // Replace a text field's text while keeping its existing look.
      private static function setFieldText(tf:TextField, s:String) : void
      {
         var fmt:TextFormat = null;
         if(tf == null)
         {
            return;
         }
         if(tf.length > 0)
         {
            fmt = tf.getTextFormat(0,1);
         }
         tf.text = s;
         if(fmt != null && s.length > 0)
         {
            tf.setTextFormat(fmt,0,s.length);
         }
      }

      // Show the Blood Echoes icon: put the icon clip on the same frame as the Soul
      // row's (where the game draws the menu icon sheet) and crop it to the sheet's
      // top-left tile. The game crops real rows itself; ours it never touches.
      private function updateIcon(row:MovieClip, soulRow:MovieClip) : void
      {
         var icon:MovieClip = row.getChildByName("Icon_0") as MovieClip;
         var soulIcon:MovieClip = soulRow != null ? soulRow.getChildByName("Icon_0") as MovieClip : null;
         if(icon == null)
         {
            return;
         }
         if(soulIcon == null)
         {
            icon.visible = false;
            return;
         }
         if(this.iconMask == null)
         {
            this.iconMask = new Shape();
            this.iconMask.graphics.beginFill(0xFFFFFF);
            this.iconMask.graphics.drawRect(0,0,ICON_SIZE,ICON_SIZE);
            this.iconMask.graphics.endFill();
            row.addChild(this.iconMask);
            icon.mask = this.iconMask;
         }
         this.iconMask.x = icon.x;
         this.iconMask.y = icon.y;
         icon.visible = soulIcon.visible;
         if(icon.currentFrame != soulIcon.currentFrame)
         {
            icon.gotoAndStop(soulIcon.currentFrame);
         }
      }

      // The game fills the label itself; write the English fallback only if it has not.
      private function updateLabel(row:MovieClip) : void
      {
         var tf:TextField = row.getChildByName(LABEL_FIELD) as TextField;
         if(tf == null || this.labelDone)
         {
            return;
         }
         if(tf.text != "" && tf.text != LABEL_PLACEHOLDER)
         {
            this.labelDone = true;
            return;
         }
         if(++this.labelFrames >= LABEL_WAIT_FRAMES)
         {
            setFieldText(tf,FALLBACK_LABEL);
            this.labelDone = true;
         }
      }

      // The game draws its numbers grey by giving each number field a colour transform
      // (multipliers 0, offsets 160 = solid #A0A0A0); the fields' own text colour is the
      // beige used for labels. Copy the transform so our number is drawn the same way.
      private static function copyTint(tf:TextField, model:TextField) : void
      {
         if(tf != null && model != null)
         {
            tf.transform.colorTransform = model.transform.colorTransform;
         }
      }

      private function nleTick(e:Event) : void
      {
         var status:MovieClip = null;
         var levelRow:MovieClip = null;
         var soulRow:MovieClip = null;
         var row:MovieClip = null;
         var levelText:String = null;
         var value:TextField = null;
         var cost:Number = 0;
         try
         {
            if(this.StatusTop == null)
            {
               return;
            }
            status = this.StatusTop.getChildByName("Status") as MovieClip;
            if(status == null)
            {
               return;
            }
            levelRow = status.getChildByName("Level") as MovieClip;
            soulRow = status.getChildByName("Soul") as MovieClip;
            row = status.getChildByName("NextLevel") as MovieClip;
            if(levelRow == null || row == null)
            {
               return;
            }
            if(soulRow != null)
            {
               row.visible = soulRow.visible;
            }
            this.updateIcon(row,soulRow);

            this.updateLabel(row);

            value = row.getChildByName("Value_0") as TextField;
            levelText = rowText(levelRow,"Value_0");
            if(levelText != this.lastLevelText)
            {
               this.lastLevelText = levelText;
               cost = nleCost(parseDigits(levelText));
               setFieldText(value,cost < 0 ? "-" : String(cost));
            }
            copyTint(value,soulRow != null ? soulRow.getChildByName("Value_0") as TextField : null);
         }
         catch(err:Error)
         {
         }
      }
   }
}
