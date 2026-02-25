import { useState, useCallback, useEffect, useRef } from "react";

// ─── Color Conversions ───────────────────────────────────────────────────────
function hexToRgb(hex) {
  const r = parseInt(hex.slice(1,3),16), g = parseInt(hex.slice(3,5),16), b = parseInt(hex.slice(5,7),16);
  return { r, g, b };
}
function rgbToHex({r,g,b}) {
  return "#" + [r,g,b].map(v => v.toString(16).padStart(2,"0")).join("");
}
function rgbToHsl({r,g,b}) {
  r/=255; g/=255; b/=255;
  const max=Math.max(r,g,b), min=Math.min(r,g,b);
  let h,s,l=(max+min)/2;
  if(max===min){ h=s=0; }
  else {
    const d=max-min;
    s=l>0.5?d/(2-max-min):d/(max+min);
    switch(max){ case r:h=(g-b)/d+(g<b?6:0);break; case g:h=(b-r)/d+2;break; case b:h=(r-g)/d+4;break; }
    h/=6;
  }
  return { h:Math.round(h*360), s:Math.round(s*100), l:Math.round(l*100) };
}
function hslToRgb(h,s,l) {
  s/=100; l/=100; h/=360;
  let r,g,b;
  if(s===0){ r=g=b=l; }
  else {
    const q=l<0.5?l*(1+s):l+s-l*s, p=2*l-q;
    const hue2rgb=(p,q,t)=>{ if(t<0)t+=1; if(t>1)t-=1; if(t<1/6)return p+(q-p)*6*t; if(t<1/2)return q; if(t<2/3)return p+(q-p)*(2/3-t)*6; return p; };
    r=hue2rgb(p,q,h+1/3); g=hue2rgb(p,q,h); b=hue2rgb(p,q,h-1/3);
  }
  return { r:Math.round(r*255), g:Math.round(g*255), b:Math.round(b*255) };
}
function rgbToCmyk({r,g,b}) {
  r/=255; g/=255; b/=255;
  const k=1-Math.max(r,g,b);
  if(k===1) return {c:0,m:0,y:0,k:100};
  return { c:Math.round((1-r-k)/(1-k)*100), m:Math.round((1-g-k)/(1-k)*100), y:Math.round((1-b-k)/(1-k)*100), k:Math.round(k*100) };
}
function hslToHex(h,s,l){ return rgbToHex(hslToRgb(h,s,l)); }
function getLuminance({r,g,b}){ return 0.2126*(r/255)+0.7152*(g/255)+0.0722*(b/255); }
function textColor(hex){ return getLuminance(hexToRgb(hex))>0.45?"#111":"#f5f5f5"; }

// ─── Harmony Generator ───────────────────────────────────────────────────────
function generateHarmony(hex, mode) {
  const rgb = hexToRgb(hex);
  const { h, s, l } = rgbToHsl(rgb);
  const clamp = v => Math.max(0,Math.min(100,v));
  switch(mode) {
    case "complementary": return [hex, hslToHex((h+180)%360,s,l)];
    case "analogous": return [hslToHex((h-30+360)%360,s,l), hex, hslToHex((h+30)%360,s,l)];
    case "triadic": return [hex, hslToHex((h+120)%360,s,l), hslToHex((h+240)%360,s,l)];
    case "tetradic": return [hex, hslToHex((h+90)%360,s,l), hslToHex((h+180)%360,s,l), hslToHex((h+270)%360,s,l)];
    case "monochromatic": return [hslToHex(h,s,clamp(l-30)), hslToHex(h,s,clamp(l-15)), hex, hslToHex(h,s,clamp(l+15)), hslToHex(h,s,clamp(l+30))];
    case "split": return [hex, hslToHex((h+150)%360,s,l), hslToHex((h+210)%360,s,l)];
    default: return [hex];
  }
}

const MODES = [
  { id:"complementary", label:"Complementario" },
  { id:"analogous", label:"Análogo" },
  { id:"triadic", label:"Triádico" },
  { id:"tetradic", label:"Tetrádico" },
  { id:"monochromatic", label:"Monocromático" },
  { id:"split", label:"Split-comp" },
];

// ─── Saved Palettes Storage ──────────────────────────────────────────────────
const STORAGE_KEY = "palettes_v1";
function loadSaved() {
  try { return JSON.parse(localStorage.getItem(STORAGE_KEY)||"[]"); } catch{ return []; }
}
function savePalettes(arr) {
  try { localStorage.setItem(STORAGE_KEY, JSON.stringify(arr)); } catch{}
}

// ─── Color Card ───────────────────────────────────────────────────────────────
function ColorCard({ hex, onUpdate }) {
  const rgb = hexToRgb(hex);
  const hsl = rgbToHsl(rgb);
  const cmyk = rgbToCmyk(rgb);
  const fg = textColor(hex);
  const [copied, setCopied] = useState(null);

  const copy = (text, label) => {
    navigator.clipboard.writeText(text).then(()=>{ setCopied(label); setTimeout(()=>setCopied(null),1200); });
  };

  const updateHsl = (key, val) => {
    const updated = { ...hsl, [key]: val };
    onUpdate(hslToHex(updated.h, updated.s, updated.l));
  };

  return (
    <div style={{ background:"#1a1a1a", borderRadius:16, overflow:"hidden", border:"1px solid #2a2a2a" }}>
      <div style={{ background:hex, height:100, display:"flex", alignItems:"center", justifyContent:"center", position:"relative" }}>
        <span style={{ color:fg, fontSize:13, fontFamily:"monospace", fontWeight:600, letterSpacing:1 }}>{hex.toUpperCase()}</span>
      </div>
      <div style={{ padding:"12px 14px" }}>
        {/* HSL Sliders */}
        {[
          { key:"h", label:"H", max:360, color:`hsl(${hsl.h},100%,50%)` },
          { key:"s", label:"S", max:100, color:`hsl(${hsl.h},${hsl.s}%,${hsl.l}%)` },
          { key:"l", label:"L", max:100, color:`hsl(${hsl.h},${hsl.s}%,${hsl.l}%)` },
        ].map(({key,label,max})=>(
          <div key={key} style={{ marginBottom:8 }}>
            <div style={{ display:"flex", justifyContent:"space-between", marginBottom:2 }}>
              <span style={{ color:"#888", fontSize:11 }}>{label}</span>
              <span style={{ color:"#ccc", fontSize:11 }}>{hsl[key]}{key==="h"?"°":"%"}</span>
            </div>
            <input type="range" min={0} max={max} value={hsl[key]}
              onChange={e=>updateHsl(key,+e.target.value)}
              style={{ width:"100%", accentColor:"#6ee7b7", height:3, cursor:"pointer" }}
            />
          </div>
        ))}
        {/* Values */}
        <div style={{ display:"grid", gridTemplateColumns:"1fr 1fr", gap:4, marginTop:10 }}>
          {[
            { label:"HEX", value:hex.toUpperCase() },
            { label:"RGB", value:`${rgb.r}, ${rgb.g}, ${rgb.b}` },
            { label:"CMYK", value:`${cmyk.c} ${cmyk.m} ${cmyk.y} ${cmyk.k}` },
            { label:"HSL", value:`${hsl.h}° ${hsl.s}% ${hsl.l}%` },
          ].map(({label,value})=>(
            <button key={label} onClick={()=>copy(value,label)}
              style={{ background: copied===label?"#6ee7b7":"#242424", border:"1px solid #333", borderRadius:8, padding:"5px 8px", cursor:"pointer", textAlign:"left", transition:"background .2s" }}>
              <div style={{ color:"#666", fontSize:9, marginBottom:1 }}>{label}</div>
              <div style={{ color: copied===label?"#111":"#ddd", fontSize:10, fontFamily:"monospace", whiteSpace:"nowrap", overflow:"hidden", textOverflow:"ellipsis" }}>{value}</div>
            </button>
          ))}
        </div>
      </div>
    </div>
  );
}

// ─── Main App ─────────────────────────────────────────────────────────────────
export default function App() {
  const [base, setBase] = useState("#3a86ff");
  const [mode, setMode] = useState("analogous");
  const [palette, setPalette] = useState(()=>generateHarmony("#3a86ff","analogous"));
  const [saved, setSaved] = useState(loadSaved);
  const [tab, setTab] = useState("editor"); // editor | saved

  useEffect(()=>{
    setPalette(generateHarmony(base, mode));
  },[base, mode]);

  const updateColor = useCallback((idx, newHex) => {
    setPalette(prev => prev.map((c,i)=>i===idx?newHex:c));
  },[]);

  const savePalette = () => {
    const entry = { id: Date.now(), colors: [...palette], mode, date: new Date().toLocaleDateString("es-MX") };
    const updated = [entry, ...saved].slice(0,20);
    setSaved(updated);
    savePalettes(updated);
  };

  const deleteSaved = (id) => {
    const updated = saved.filter(p=>p.id!==id);
    setSaved(updated);
    savePalettes(updated);
  };

  const loadPalette = (p) => {
    setPalette([...p.colors]);
    setTab("editor");
  };

  return (
    <div style={{ minHeight:"100vh", background:"#111", color:"#eee", fontFamily:"'Inter',sans-serif", padding:"24px 20px" }}>
      {/* Header */}
      <div style={{ maxWidth:900, margin:"0 auto" }}>
        <div style={{ display:"flex", justifyContent:"space-between", alignItems:"center", marginBottom:24 }}>
          <div>
            <h1 style={{ margin:0, fontSize:20, fontWeight:700, letterSpacing:-0.5 }}>🎨 Paletas</h1>
            <p style={{ margin:0, color:"#666", fontSize:12 }}>Herramienta personal de color</p>
          </div>
          <div style={{ display:"flex", gap:8 }}>
            {["editor","saved"].map(t=>(
              <button key={t} onClick={()=>setTab(t)}
                style={{ background:tab===t?"#6ee7b7":"#1e1e1e", color:tab===t?"#111":"#888", border:"1px solid #2a2a2a", borderRadius:8, padding:"6px 14px", fontSize:12, cursor:"pointer", fontWeight:tab===t?600:400 }}>
                {t==="editor"?"Editor":`Guardadas (${saved.length})`}
              </button>
            ))}
          </div>
        </div>

        {tab==="editor" && <>
          {/* Controls */}
          <div style={{ background:"#1a1a1a", borderRadius:16, padding:16, marginBottom:20, border:"1px solid #2a2a2a", display:"flex", flexWrap:"wrap", gap:16, alignItems:"center" }}>
            <div style={{ display:"flex", alignItems:"center", gap:12 }}>
              <label style={{ color:"#888", fontSize:12 }}>Color base</label>
              <div style={{ position:"relative" }}>
                <input type="color" value={base} onChange={e=>setBase(e.target.value)}
                  style={{ width:48, height:36, border:"none", background:"none", cursor:"pointer", padding:0 }} />
              </div>
              <span style={{ fontFamily:"monospace", fontSize:13, color:"#ccc" }}>{base.toUpperCase()}</span>
            </div>
            <div style={{ display:"flex", gap:6, flexWrap:"wrap", flex:1 }}>
              {MODES.map(m=>(
                <button key={m.id} onClick={()=>setMode(m.id)}
                  style={{ background:mode===m.id?"#6ee7b7":"#242424", color:mode===m.id?"#111":"#888", border:"1px solid #333", borderRadius:8, padding:"5px 11px", fontSize:11, cursor:"pointer", fontWeight:mode===m.id?600:400, transition:"all .15s" }}>
                  {m.label}
                </button>
              ))}
            </div>
            <button onClick={savePalette}
              style={{ background:"#6ee7b7", color:"#111", border:"none", borderRadius:8, padding:"7px 16px", fontSize:12, fontWeight:700, cursor:"pointer" }}>
              Guardar
            </button>
          </div>

          {/* Palette strip preview */}
          <div style={{ display:"flex", borderRadius:12, overflow:"hidden", marginBottom:20, height:44 }}>
            {palette.map((c,i)=>(
              <div key={i} style={{ flex:1, background:c, display:"flex", alignItems:"center", justifyContent:"center" }}>
                <span style={{ color:textColor(c), fontSize:10, fontFamily:"monospace", opacity:0.8 }}>{c.toUpperCase()}</span>
              </div>
            ))}
          </div>

          {/* Color Cards */}
          <div style={{ display:"grid", gridTemplateColumns:`repeat(${Math.min(palette.length,5)}, 1fr)`, gap:12 }}>
            {palette.map((c,i)=>(
              <ColorCard key={i} hex={c} onUpdate={h=>updateColor(i,h)} />
            ))}
          </div>
        </>}

        {tab==="saved" && (
          <div>
            {saved.length===0 && <div style={{ color:"#555", textAlign:"center", paddingTop:60, fontSize:14 }}>No hay paletas guardadas aún.</div>}
            {saved.map(p=>(
              <div key={p.id} style={{ background:"#1a1a1a", borderRadius:14, padding:14, marginBottom:12, border:"1px solid #2a2a2a" }}>
                <div style={{ display:"flex", justifyContent:"space-between", alignItems:"center", marginBottom:10 }}>
                  <span style={{ color:"#666", fontSize:11 }}>{p.mode} · {p.date}</span>
                  <div style={{ display:"flex", gap:6 }}>
                    <button onClick={()=>loadPalette(p)} style={{ background:"#242424", color:"#6ee7b7", border:"1px solid #333", borderRadius:6, padding:"4px 10px", fontSize:11, cursor:"pointer" }}>Cargar</button>
                    <button onClick={()=>deleteSaved(p.id)} style={{ background:"#242424", color:"#f87171", border:"1px solid #333", borderRadius:6, padding:"4px 10px", fontSize:11, cursor:"pointer" }}>✕</button>
                  </div>
                </div>
                <div style={{ display:"flex", borderRadius:8, overflow:"hidden", height:36 }}>
                  {p.colors.map((c,i)=>(
                    <div key={i} style={{ flex:1, background:c }} title={c} />
                  ))}
                </div>
                <div style={{ display:"flex", gap:6, marginTop:8, flexWrap:"wrap" }}>
                  {p.colors.map((c,i)=>(
                    <span key={i} style={{ fontFamily:"monospace", fontSize:10, color:"#666" }}>{c.toUpperCase()}</span>
                  ))}
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}
