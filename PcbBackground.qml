import QtQuick

Canvas {
    id: root
    anchors.fill: parent

    readonly property int  chipHalf:      150
    readonly property int  traceGap:      13
    readonly property real pulseSpeedMin: 0.05
    readonly property real pulseSpeedMax: 0.18
    readonly property int  pulseCount:   48
    readonly property real pulseLen:     0.22

    property var  _traces: []
    property var  _pulses: []
    property real _time:   0

    function _h(n) {
        var x = Math.imul(n ^ (n >>> 16), 0x45d9f3b) >>> 0
        x = Math.imul(x ^ (x >>> 16), 0x45d9f3b) >>> 0
        return ((x ^ (x >>> 16)) >>> 0) / 0xffffffff
    }

    function _build() {
        var W = width, H = height
        if (W < 10 || H < 10) return
        var cx = W * 0.5, cy = H * 0.5
        var CS = chipHalf, G = traceGap
        var traces = []

        // Pin zone: keep pins away from chip corners
        var PIN_MAX = CS * 0.82

        function slen(pts) {
            var l = 0
            for (var i = 0; i < pts.length-1; i++) {
                var dx=pts[i+1].x-pts[i].x, dy=pts[i+1].y-pts[i].y
                l += Math.sqrt(dx*dx+dy*dy)
            }
            return l
        }
        function add(pts) {
            var l = slen(pts)
            if (l > G*2) traces.push({ pts: pts, len: l })
        }

        // ── Core routing rule ─────────────────────────────────────────────────
        // Each side owns ONLY its own screen edge.
        // Right side pins → all traces exit the RIGHT screen edge.
        //   The chamfer shifts them UP or DOWN along the right edge.
        // Left side pins  → all traces exit the LEFT screen edge.
        // Top side pins   → all traces exit the TOP screen edge.
        // Bottom side pins→ all traces exit the BOTTOM screen edge.
        //
        // This means:
        //   Right side trace: px=cx+CS → stub right → 45° up/down → straight RIGHT to W
        //   Top side trace:   py=cy-CS → stub up   → 45° left/right → straight UP to 0
        //
        // The chamfer shift determines WHERE on the screen edge they land,
        // spreading the bundle out along that edge. No side ever crosses
        // into another side's edge territory.

        function bundleRight(pinCenter, count, stub, chamfer, flip) {
            // flip: -1=chamfer upward (land higher on right edge), +1=downward
            var halfSpan = (count-1) * 0.5 * G
            var pc = Math.max(-(PIN_MAX-halfSpan), Math.min(PIN_MAX-halfSpan, pinCenter))
            for (var n = 0; n < count; n++) {
                var ofs = (n - (count-1)*0.5) * G
                var py  = cy + pc + ofs
                var px  = cx + CS
                // run right (stub), 45° shift (chamfer), run right to edge
                var ax  = px + stub
                var bx  = ax + chamfer, by = py + flip * chamfer
                add([{x:px,y:py},{x:ax,y:py},{x:bx,y:by},{x:W-2,y:by}])
            }
        }

        function bundleLeft(pinCenter, count, stub, chamfer, flip) {
            var halfSpan = (count-1) * 0.5 * G
            var pc = Math.max(-(PIN_MAX-halfSpan), Math.min(PIN_MAX-halfSpan, pinCenter))
            for (var n = 0; n < count; n++) {
                var ofs = (n - (count-1)*0.5) * G
                var py  = cy + pc + ofs
                var px  = cx - CS
                var ax  = px - stub
                var bx  = ax - chamfer, by = py + flip * chamfer
                add([{x:px,y:py},{x:ax,y:py},{x:bx,y:by},{x:2,y:by}])
            }
        }

        function bundleTop(pinCenter, count, stub, chamfer, flip) {
            // flip: -1=chamfer leftward, +1=rightward
            var halfSpan = (count-1) * 0.5 * G
            var pc = Math.max(-(PIN_MAX-halfSpan), Math.min(PIN_MAX-halfSpan, pinCenter))
            for (var n = 0; n < count; n++) {
                var ofs = (n - (count-1)*0.5) * G
                var px  = cx + pc + ofs
                var py  = cy - CS
                var ay  = py - stub
                var bx  = px + flip * chamfer, by = ay - chamfer
                add([{x:px,y:py},{x:px,y:ay},{x:bx,y:by},{x:bx,y:2}])
            }
        }

        function bundleBottom(pinCenter, count, stub, chamfer, flip) {
            var halfSpan = (count-1) * 0.5 * G
            var pc = Math.max(-(PIN_MAX-halfSpan), Math.min(PIN_MAX-halfSpan, pinCenter))
            for (var n = 0; n < count; n++) {
                var ofs = (n - (count-1)*0.5) * G
                var px  = cx + pc + ofs
                var py  = cy + CS
                var ay  = py + stub
                var bx  = px + flip * chamfer, by = ay + chamfer
                add([{x:px,y:py},{x:px,y:ay},{x:bx,y:by},{x:bx,y:H-2}])
            }
        }

        // ── RIGHT side — exits right screen edge only ─────────────────────────
        // Upper pins (negative offset) chamfer upward (flip=-1)
        // Stagger stubs so inner bundle turns earlier → lands closer to cy on right edge
        // Outer bundle turns later → lands further from cy → no crossing
        bundleRight( -G*1,  4, G*1,  G*4,  -1)
        bundleRight( -G*6,  5, G*3,  G*10, -1)
        bundleRight(-G*11,  4, G*6,  G*17, -1)
        bundleRight(-G*16,  3, G*9,  G*24, -1)

        // Lower pins chamfer downward (flip=+1)
        bundleRight(  G*1,  4, G*1,  G*4,   1)
        bundleRight(  G*6,  5, G*3,  G*10,  1)
        bundleRight( G*11,  4, G*6,  G*17,  1)
        bundleRight( G*16,  3, G*9,  G*24,  1)

        // ── LEFT side — exits left screen edge only ───────────────────────────
        bundleLeft( -G*1,  4, G*1,  G*4,  -1)
        bundleLeft( -G*6,  5, G*3,  G*10, -1)
        bundleLeft(-G*11,  4, G*6,  G*17, -1)
        bundleLeft(-G*16,  3, G*9,  G*24, -1)

        bundleLeft(  G*1,  4, G*1,  G*4,   1)
        bundleLeft(  G*6,  5, G*3,  G*10,  1)
        bundleLeft( G*11,  4, G*6,  G*17,  1)
        bundleLeft( G*16,  3, G*9,  G*24,  1)

        // ── TOP side — exits top screen edge only ─────────────────────────────
        // Left pins chamfer leftward (flip=-1), right pins chamfer rightward (flip=+1)
        bundleTop( -G*1,  4, G*1,  G*4,  -1)
        bundleTop( -G*6,  5, G*3,  G*10, -1)
        bundleTop(-G*11,  4, G*6,  G*17, -1)
        bundleTop(-G*16,  3, G*9,  G*24, -1)

        bundleTop(  G*1,  4, G*1,  G*4,   1)
        bundleTop(  G*6,  5, G*3,  G*10,  1)
        bundleTop( G*11,  4, G*6,  G*17,  1)
        bundleTop( G*16,  3, G*9,  G*24,  1)

        // ── BOTTOM side — exits bottom screen edge only ───────────────────────
        bundleBottom( -G*1,  4, G*1,  G*4,  -1)
        bundleBottom( -G*6,  5, G*3,  G*10, -1)
        bundleBottom(-G*11,  4, G*6,  G*17, -1)
        bundleBottom(-G*16,  3, G*9,  G*24, -1)

        bundleBottom(  G*1,  4, G*1,  G*4,   1)
        bundleBottom(  G*6,  5, G*3,  G*10,  1)
        bundleBottom( G*11,  4, G*6,  G*17,  1)
        bundleBottom( G*16,  3, G*9,  G*24,  1)

        _traces = traces

        var pulses = []
        for (var p = 0; p < pulseCount; p++) {
            pulses.push({
                traceIdx: Math.floor((p / pulseCount) * traces.length),
                head:     _h(p*41+11),
                speed:    pulseSpeedMin + _h(p*53+7) * (pulseSpeedMax - pulseSpeedMin)
            })
        }
        _pulses = pulses
    }

    function _ptAt(pts, len, t) {
        var target=t*len, acc=0
        for (var i=0; i<pts.length-1; i++) {
            var dx=pts[i+1].x-pts[i].x, dy=pts[i+1].y-pts[i].y
            var s=Math.sqrt(dx*dx+dy*dy)
            if (acc+s>=target){var f=(target-acc)/s;return{x:pts[i].x+dx*f,y:pts[i].y+dy*f}}
            acc+=s
        }
        return pts[pts.length-1]
    }

    onPaint: {
        var ctx=getContext("2d")
        ctx.clearRect(0,0,width,height)
        var cx=width*0.5, cy=height*0.5, CS=chipHalf
        ctx.lineJoin="round"; ctx.lineCap="round"

        for (var i=0; i<_traces.length; i++) {
            var pts=_traces[i].pts
            ctx.beginPath(); ctx.moveTo(pts[0].x,pts[0].y)
            for (var j=1; j<pts.length; j++) {
                if (j<pts.length-1) ctx.arcTo(pts[j].x,pts[j].y,pts[j+1].x,pts[j+1].y,7)
                else ctx.lineTo(pts[j].x,pts[j].y)
            }
            ctx.strokeStyle="rgba(125,158,125,0.26)"; ctx.lineWidth=1.3; ctx.stroke()
            var ep=pts[pts.length-1]
            ctx.beginPath(); ctx.arc(ep.x,ep.y,5,0,Math.PI*2)
            ctx.strokeStyle="rgba(125,158,125,0.32)"; ctx.lineWidth=1.0; ctx.stroke()
            ctx.beginPath(); ctx.arc(ep.x,ep.y,2,0,Math.PI*2)
            ctx.fillStyle="rgba(125,158,125,0.28)"; ctx.fill()
        }

        for (var pi=0; pi<_pulses.length; pi++) {
            var pulse=_pulses[pi], tr=_traces[pulse.traceIdx]
            if (!tr) continue
            var head=pulse.head, tail=Math.max(0,head-pulseLen)
            var fade=head>0.82?(1.0-head)/0.18:1.0
            var hPt=_ptAt(tr.pts,tr.len,head), tPt=_ptAt(tr.pts,tr.len,tail)
            var tD=tail*tr.len, hD=head*tr.len, acc=0, started=false
            ctx.beginPath()
            for (var k=0; k<tr.pts.length-1; k++) {
                var pdx=tr.pts[k+1].x-tr.pts[k].x, pdy=tr.pts[k+1].y-tr.pts[k].y
                var sl=Math.sqrt(pdx*pdx+pdy*pdy)
                if (acc+sl<tD){acc+=sl;continue} if(acc>hD)break
                var f0=Math.max(0,(tD-acc)/sl), f1=Math.min(1,(hD-acc)/sl)
                if (!started){ctx.moveTo(tr.pts[k].x+pdx*f0,tr.pts[k].y+pdy*f0);started=true}
                ctx.lineTo(tr.pts[k].x+pdx*f1,tr.pts[k].y+pdy*f1); acc+=sl
            }
            var g=ctx.createLinearGradient(tPt.x,tPt.y,hPt.x,hPt.y)
            g.addColorStop(0,"rgba(125,200,125,0.0)")
            g.addColorStop(1,"rgba(160,240,160,"+(fade*0.95)+")")
            ctx.strokeStyle=g; ctx.lineWidth=2.0; ctx.lineCap="round"; ctx.stroke()
            ctx.beginPath(); ctx.arc(hPt.x,hPt.y,2,0,Math.PI*2)
            ctx.fillStyle="rgba(200,255,200,"+(fade*0.9)+")"; ctx.fill()
        }

        // chip
        var cR=10
        var glow=ctx.createRadialGradient(cx,cy,CS*0.4,cx,cy,CS*1.8)
        glow.addColorStop(0,"rgba(125,158,125,0.07)"); glow.addColorStop(1,"rgba(0,0,0,0)")
        ctx.fillStyle=glow; ctx.fillRect(cx-CS*2,cy-CS*2,CS*4,CS*4)
        ctx.beginPath()
        ctx.moveTo(cx-CS+cR,cy-CS); ctx.arcTo(cx+CS,cy-CS,cx+CS,cy+CS,cR)
        ctx.arcTo(cx+CS,cy+CS,cx-CS,cy+CS,cR); ctx.arcTo(cx-CS,cy+CS,cx-CS,cy-CS,cR)
        ctx.arcTo(cx-CS,cy-CS,cx+CS,cy-CS,cR); ctx.closePath()
        ctx.fillStyle="rgba(5,9,7,0.97)"; ctx.fill()
        ctx.strokeStyle="rgba(125,158,125,0.55)"; ctx.lineWidth=1.4; ctx.stroke()
        var iC=CS*0.76
        ctx.strokeStyle="rgba(125,158,125,0.18)"; ctx.lineWidth=0.8
        ctx.strokeRect(cx-iC,cy-iC,iC*2,iC*2)
        var dC=CS*0.42
        ctx.strokeStyle="rgba(125,158,125,0.26)"; ctx.lineWidth=0.7
        ctx.strokeRect(cx-dC,cy-dC,dC*2,dC*2)
        var sp=dC*1.66/6; ctx.fillStyle="rgba(125,158,125,0.20)"
        for (var r=0;r<6;r++) for (var c=0;c<6;c++){
            ctx.beginPath(); ctx.arc(cx-dC*0.83+c*sp,cy-dC*0.83+r*sp,1.5,0,Math.PI*2); ctx.fill()
        }
        var PW=3,PH=7,pCount=Math.floor(CS*1.8/traceGap),pStart=-(pCount-1)*traceGap*0.5
        ctx.fillStyle="rgba(125,158,125,0.40)"
        for (var pn=0;pn<pCount;pn++){
            var pO=pStart+pn*traceGap
            ctx.fillRect(cx+pO-PW*0.5,cy-CS-PH,PW,PH)
            ctx.fillRect(cx+pO-PW*0.5,cy+CS,PW,PH)
            ctx.fillRect(cx-CS-PH,cy+pO-PW*0.5,PH,PW)
            ctx.fillRect(cx+CS,cy+pO-PW*0.5,PH,PW)
        }
        var mk=14; ctx.strokeStyle="rgba(125,158,125,0.36)"; ctx.lineWidth=1.0
        var crns=[{x:cx-CS,y:cy-CS,mx:1,my:1},{x:cx+CS,y:cy-CS,mx:-1,my:1},
                  {x:cx-CS,y:cy+CS,mx:1,my:-1},{x:cx+CS,y:cy+CS,mx:-1,my:-1}]
        for (var ci=0;ci<4;ci++){
            var co=crns[ci]
            ctx.beginPath(); ctx.moveTo(co.x+co.mx*mk,co.y)
            ctx.lineTo(co.x,co.y); ctx.lineTo(co.x,co.y+co.my*mk); ctx.stroke()
        }
        var vg=ctx.createRadialGradient(cx,cy,CS,cx,cy,Math.max(width,height)*0.82)
        vg.addColorStop(0,"rgba(0,0,0,0)"); vg.addColorStop(1,"rgba(0,0,0,0.90)")
        ctx.fillStyle=vg; ctx.fillRect(0,0,width,height)
    }

    function _tick(dt) {
        _time+=dt
        for (var i=0; i<_pulses.length; i++){
            _pulses[i].head+=_pulses[i].speed*dt
            if (_pulses[i].head>=1.0){
                _pulses[i].head=0
                _pulses[i].traceIdx=Math.floor(_h(Math.round(_time*1000)+i*37)*_traces.length)
                _pulses[i].speed=pulseSpeedMin+_h(Math.round(_time*500)+i*53)*(pulseSpeedMax-pulseSpeedMin)
            }
        }
        requestPaint()
    }

    onWidthChanged:  { _build(); requestPaint() }
    onHeightChanged: { _build(); requestPaint() }
    Timer { interval:16; running:true; repeat:true; onTriggered: root._tick(0.016) }
}
