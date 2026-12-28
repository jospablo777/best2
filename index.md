

<!-- index.md is the home page of the site and is generated from index.qmd, which takes the page of pkgdown/explainer-page.html and the README from its installation on. Please edit those files. -->

# best2 <a href="https://jospablo777.github.io/best2/"><img src="man/figures/logo.png" align="right" height="139" alt="Logo of best2: a drinking cap that says #1, with bottles A and B whose tubes meet in a bell curve"></a>

<style>
/* The page takes its colours from the theme of the site, light or dark. The
   charts take theirs from best_style(): orange for the reference, blue for the
   treatment and for the difference, grey for the ROPE. */
.b2x{--bg:var(--bs-body-bg);--ink:var(--bs-body-color);--soft:var(--bs-secondary-color);--line:var(--bs-border-color);--panel:rgba(var(--bs-body-color-rgb),.06);--link:var(--bs-link-color);--a:#e06c2c;--b:#3b8ae8;--rope:#8f8e88}
.b2x *{box-sizing:border-box;min-width:0}
.b2x{container:b2x/inline-size;clear:both}
.b2x h3{font-size:19px}
.b2x code{font:14.5px/1.4 ui-monospace,Menlo,monospace;overflow-wrap:anywhere}
.b2x .band{margin-bottom:40px}
.b2x .scroll{overflow-x:auto}
.b2x .scroll>svg{min-width:700px}
.b2x svg{display:block;width:100%;height:auto}
.b2x svg text{font-family:inherit;fill:currentColor}
.b2x figure{margin:0}
.b2x figcaption{font-size:14.5px;color:var(--soft);margin-top:12px;max-width:80ch}
.b2x .two{display:grid;grid-template-columns:minmax(0,1.1fr) minmax(0,1fr);gap:clamp(20px,4vw,56px);align-items:start}
@container b2x (max-width:860px){.b2x .two{grid-template-columns:minmax(0,1fr)}}
.b2x table{border-collapse:collapse;width:100%;font-size:15px}
.b2x th,.b2x td{text-align:left;vertical-align:top;padding:10px 12px;border-bottom:1px solid var(--line)}
.b2x th{font-weight:600}
.b2x .lab{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,1fr) minmax(0,1fr);gap:14px 24px;margin:0 0 20px}
@container b2x (max-width:760px){.b2x .lab{grid-template-columns:minmax(0,1fr)}}
.b2x label{display:block;font-size:14.5px;font-weight:600}
.b2x label output{font-weight:500;color:var(--soft);margin-left:6px}
.b2x input[type=range]{width:100%;height:44px;accent-color:var(--link)}
.b2x select,.b2x button{font:inherit;font-size:16px;min-height:44px;border-radius:6px;border:1px solid var(--line);background:var(--bg);color:var(--ink);padding:0 14px;width:100%;margin-top:4px}
.b2x button{border-color:var(--link);color:var(--link);cursor:pointer}
.b2x button:hover{background:var(--panel)}
.b2x :focus-visible{outline:3px solid var(--link);outline-offset:2px}
.b2x .sim{display:grid;grid-template-columns:minmax(0,1.6fr) minmax(0,1fr);gap:clamp(16px,3vw,36px)}
@container b2x (max-width:900px){.b2x .sim{grid-template-columns:minmax(0,1fr)}}
.b2x .card{border:1px solid var(--line);border-radius:6px;padding:16px 18px}
.b2x .card>h3:first-child{margin-top:0}
.b2x .figs{display:grid;grid-template-columns:repeat(auto-fit,minmax(130px,1fr));gap:10px;margin:14px 0}
.b2x .fig b{display:block;font-weight:600;font-size:26px;line-height:1.1}
.b2x .fig span{font-size:13.5px;color:var(--soft)}
.b2x .zone{display:grid;grid-template-columns:8.5em minmax(0,1fr) 3.6em;gap:10px;align-items:center;font-size:14.5px;margin:6px 0}
.b2x .track{position:relative;height:22px;background:var(--panel);border-radius:4px}
.b2x .track i{position:absolute;inset:0 auto 0 0;border-radius:4px}
.b2x .track em{position:absolute;top:-4px;bottom:-4px;left:95%;border-left:2px dashed var(--ink)}
.b2x .verdict{font-weight:600;font-size:22px;line-height:1.2;margin:12px 0 4px}
.b2x .note{font-size:13.5px;color:var(--soft)}
.b2x .peek .row{display:grid;grid-template-columns:minmax(0,15em) minmax(0,1fr);gap:14px;align-items:center;margin:10px 0}
.b2x .peek .bar{height:30px;border-radius:0 4px 4px 0;background:var(--b);position:relative}
.b2x .peek .bar.hi{background:var(--a)}
.b2x .peek .bar span{position:absolute;left:calc(100% + 8px);top:4px;font-weight:600;white-space:nowrap}
.b2x .peek .who{font-size:15px}
.b2x .peek .who small{display:block;color:var(--soft);font-size:13.5px}
.b2x .foot{font-size:14.5px}
.b2x .foot ol{padding-left:1.2em}
.b2x .foot li{margin-bottom:6px}
.b2x .logos{display:flex;flex-wrap:wrap;gap:22px;align-items:center;margin:8px 0 18px}
.b2x .logos img{height:46px;width:auto;margin-right:22px}
@container b2x (max-width:600px){.b2x .peek .row{grid-template-columns:minmax(0,1fr);gap:4px}.b2x table{font-size:13.5px}.b2x .stack thead{display:none}.b2x .stack tr{display:grid;padding-block:10px}.b2x .stack td{display:flow-root;border:0;padding:3px 0;padding-inline-start:8em;text-align:start}.b2x .stack td::before{content:attr(data-l);float:inline-start;width:7.5em;margin-inline-start:-8em;white-space:normal;font-weight:600}.b2x .stack td:empty{display:none}}
@media(prefers-reduced-motion:reduce){.b2x *{transition:none!important}}
.b2x table{color:inherit;margin:0}
.b2x th,.b2x td{background:transparent}
.b2x svg .halo{paint-order:stroke;stroke:var(--bg);stroke-width:4px;stroke-linejoin:round}
.b2x figure{margin:0}
</style>
<script>new MutationObserver(()=>{for(const c of document.querySelectorAll('.b2x .stack td:not([data-l])')){let i=0,p=c;while(p=p.previousElementSibling)i+=p.colSpan;c.dataset.l=c.closest('table').rows[0].cells[i]?.textContent||''}}).observe(document,{childList:true,subtree:true})</script>
<div class="b2x">
<div class="band">
<div class="wrap">
<p>best2 follows BEST, the Bayesian estimation of Kruschke (2013). A model describes each group with a t distribution, Stan draws thousands of plausible values of its parameters, and the decision comes from where the draws of the difference fall. Below, each step in a picture, a small version of the model running on simulated data, and the t-test with its p-value on the same data.</p>
<figure>
<div class="scroll">
<svg viewBox="0 0 1200 296" role="img" aria-label="Pipeline: the rows of two groups enter best_fit in R, a t model with priors gives the log density, Stan's NUTS sampler draws from the posterior, the draws of the difference form a distribution with an HDI and a ROPE, and the share of draws in each zone gives the decision.">
<defs>
<marker id="b2x-ar" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0 0L10 5L0 10z" fill="currentColor"/></marker>
</defs>
<g font-size="18">
<!-- Step names -->
<g font-family="inherit" font-weight="600" font-size="25">
<text x="20" y="34">Data</text><text x="262" y="34">Model</text><text x="512" y="34">Sampler</text><text x="742" y="34">Posterior</text><text x="1010" y="34">Decision</text>
</g>
<g fill="var(--soft)" style="fill:var(--soft)" font-size="16">
<text x="20" y="56">rows of two groups</text><text x="262" y="56">t likelihood and priors</text><text x="512" y="56">NUTS, 4 chains</text><text x="742" y="56">draws of μB − μA</text><text x="1010" y="56">draws per zone</text>
</g>
<!-- Data: two dot strips -->
<rect x="20" y="76" width="200" height="200" rx="8" fill="var(--panel)"/>
<text x="36" y="104" font-weight="600">A, reference</text>
<g id="b2x-dotsA" fill="var(--a)"></g>
<text x="36" y="186" font-weight="600">B, treatment</text>
<g id="b2x-dotsB" fill="var(--b)"></g>
<image href="data:image/svg+xml;base64,PCEtLQpDb3B5cmlnaHQgKEMpIDIwMTUtMjAxNiBUaGUgUiBGb3VuZGF0aW9uCgpZb3UgY2Fu
IGRpc3RyaWJ1dGUgdGhpcyBsb2dvIHVuZGVyIHRoZSB0ZXJtcyBvZiB0aGUgQ3JlYXRpdmUK
Q29tbW9ucyBBdHRyaWJ1dGlvbi1TaGFyZUFsaWtlIDQuMCBJbnRlcm5hdGlvbmFsIGxpY2Vu
c2UgKENDLUJZLVNBCjQuMCkgb3IgKGF0IHlvdXIgb3B0aW9uKSB0aGUgR05VIEdlbmVyYWwg
UHVibGljIExpY2Vuc2UgdmVyc2lvbiAyCihHUEwtMikuCgpUaGlzIHByb2dyYW0gaXMgZGlz
dHJpYnV0ZWQgaW4gdGhlIGhvcGUgdGhhdCBpdCB3aWxsIGJlIHVzZWZ1bCwKYnV0IFdJVEhP
VVQgQU5ZIFdBUlJBTlRZOyB3aXRob3V0IGV2ZW4gdGhlIGltcGxpZWQgd2FycmFudHkgb2YK
TUVSQ0hBTlRBQklMSVRZIG9yIEZJVE5FU1MgRk9SIEEgUEFSVElDVUxBUiBQVVJQT1NFLiAg
CgpZb3Ugc2hvdWxkIGhhdmUgcmVjZWl2ZWQgYSBjb3B5IG9mIHRoZSBHTlUgR2VuZXJhbCBQ
dWJsaWMgTGljZW5zZQphbG9uZyB3aXRoIHRoaXMgcHJvZ3JhbTsgaWYgbm90LCBhIGNvcHkg
aXMgYXZhaWxhYmxlIGF0Cmh0dHBzOi8vd3d3LlItcHJvamVjdC5vcmcvTGljZW5zZXMvCgpU
aGUgdGV4dCBvZiB0aGUgQ0MgQlktU0EgNC4wIGxpY2Vuc2UgaXMgYXZhaWxhYmxlIGF0Cmh0
dHBzOi8vY3JlYXRpdmVjb21tb25zLm9yZy9saWNlbnNlcy9ieS1zYS80LjAvCi0tPgo8c3Zn
IHhtbG5zPSJodHRwOi8vd3d3LnczLm9yZy8yMDAwL3N2ZyIgeG1sbnM6eGxpbms9Imh0dHA6
Ly93d3cudzMub3JnLzE5OTkveGxpbmsiIHByZXNlcnZlQXNwZWN0UmF0aW89InhNaWRZTWlk
IiB3aWR0aD0iNzI0IiBoZWlnaHQ9IjU2MSIgdmlld0JveD0iMCAwIDcyNCA1NjEiPgogIDxk
ZWZzPgogICAgPGxpbmVhckdyYWRpZW50IGlkPSJncmFkaWVudEZpbGwtMSIgeDE9IjAiIHgy
PSIxIiB5MT0iMCIgeTI9IjEiIGdyYWRpZW50VW5pdHM9Im9iamVjdEJvdW5kaW5nQm94IiBz
cHJlYWRNZXRob2Q9InBhZCI+CiAgICAgIDxzdG9wIG9mZnNldD0iMCIgc3RvcC1jb2xvcj0i
cmdiKDIwMywyMDYsMjA4KSIgc3RvcC1vcGFjaXR5PSIxIi8+CiAgICAgIDxzdG9wIG9mZnNl
dD0iMSIgc3RvcC1jb2xvcj0icmdiKDEzMiwxMzEsMTM5KSIgc3RvcC1vcGFjaXR5PSIxIi8+
CiAgICA8L2xpbmVhckdyYWRpZW50PgogICAgPGxpbmVhckdyYWRpZW50IGlkPSJncmFkaWVu
dEZpbGwtMiIgeDE9IjAiIHgyPSIxIiB5MT0iMCIgeTI9IjEiIGdyYWRpZW50VW5pdHM9Im9i
amVjdEJvdW5kaW5nQm94IiBzcHJlYWRNZXRob2Q9InBhZCI+CiAgICAgIDxzdG9wIG9mZnNl
dD0iMCIgc3RvcC1jb2xvcj0icmdiKDM5LDEwOSwxOTUpIiBzdG9wLW9wYWNpdHk9IjEiLz4K
ICAgICAgPHN0b3Agb2Zmc2V0PSIxIiBzdG9wLWNvbG9yPSJyZ2IoMjIsOTIsMTcwKSIgc3Rv
cC1vcGFjaXR5PSIxIi8+CiAgICA8L2xpbmVhckdyYWRpZW50PgogIDwvZGVmcz4KICA8cGF0
aCBkPSJNMzYxLjQ1Myw0ODUuOTM3IEMxNjIuMzI5LDQ4NS45MzcgMC45MDYsMzc3LjgyOCAw
LjkwNiwyNDQuNDY5IEMwLjkwNiwxMTEuMTA5IDE2Mi4zMjksMy4wMDAgMzYxLjQ1MywzLjAw
MCBDNTYwLjU3OCwzLjAwMCA3MjIuMDAwLDExMS4xMDkgNzIyLjAwMCwyNDQuNDY5IEM3MjIu
MDAwLDM3Ny44MjggNTYwLjU3OCw0ODUuOTM3IDM2MS40NTMsNDg1LjkzNyBaTTQxNi42NDEs
OTcuNDA2IEMyNjUuMjg5LDk3LjQwNiAxNDIuNTk0LDE3MS4zMTQgMTQyLjU5NCwyNjIuNDg0
IEMxNDIuNTk0LDM1My42NTQgMjY1LjI4OSw0MjcuNTYyIDQxNi42NDEsNDI3LjU2MiBDNTY3
Ljk5Miw0MjcuNTYyIDY3OS42ODcsMzc3LjAzMyA2NzkuNjg3LDI2Mi40ODQgQzY3OS42ODcs
MTQ3Ljk3MSA1NjcuOTkyLDk3LjQwNiA0MTYuNjQxLDk3LjQwNiBaIiBmaWxsPSJ1cmwoI2dy
YWRpZW50RmlsbC0xKSIgZmlsbC1ydWxlPSJldmVub2RkIi8+CiAgPHBhdGggZD0iTTU1MC4w
MDAsMzc3LjAwMCBDNTUwLjAwMCwzNzcuMDAwIDU3MS44MjIsMzgzLjU4NSA1ODQuNTAwLDM5
MC4wMDAgQzU4OC44OTksMzkyLjIyNiA1OTYuNTEwLDM5Ni42NjggNjAyLjAwMCw0MDIuNTAw
IEM2MDcuMzc4LDQwOC4yMTIgNjEwLjAwMCw0MTQuMDAwIDYxMC4wMDAsNDE0LjAwMCBMNjk2
LjAwMCw1NTkuMDAwIEw1NTcuMDAwLDU1OS4wNjIgTDQ5Mi4wMDAsNDM3LjAwMCBDNDkyLjAw
MCw0MzcuMDAwIDQ3OC42OTAsNDE0LjEzMSA0NzAuNTAwLDQwNy41MDAgQzQ2My42NjgsNDAx
Ljk2OSA0NjAuNzU1LDQwMC4wMDAgNDU0LjAwMCw0MDAuMDAwIEM0NDkuMjk4LDQwMC4wMDAg
NDIwLjk3NCw0MDAuMDAwIDQyMC45NzQsNDAwLjAwMCBMNDIxLjAwMCw1NTguOTc0IEwyOTgu
MDAwLDU1OS4wMjYgTDI5OC4wMDAsMTUyLjkzOCBMNTQ1LjAwMCwxNTIuOTM4IEM1NDUuMDAw
LDE1Mi45MzggNjU3LjUwMCwxNTQuOTY3IDY1Ny41MDAsMjYyLjAwMCBDNjU3LjUwMCwzNjku
MDMzIDU1MC4wMDAsMzc3LjAwMCA1NTAuMDAwLDM3Ny4wMDAgWk00OTYuNTAwLDI0MS4wMjQg
TDQyMi4wMzcsMjQwLjk3NiBMNDIyLjAwMCwzMTAuMDI2IEw0OTYuNTAwLDMxMC4wMDIgQzQ5
Ni41MDAsMzEwLjAwMiA1MzEuMDAwLDMwOS44OTUgNTMxLjAwMCwyNzQuODc3IEM1MzEuMDAw
LDIzOS4xNTUgNDk2LjUwMCwyNDEuMDI0IDQ5Ni41MDAsMjQxLjAyNCBaIiBmaWxsPSJ1cmwo
I2dyYWRpZW50RmlsbC0yKSIgZmlsbC1ydWxlPSJldmVub2RkIi8+Cjwvc3ZnPgo=" x="36" y="236" width="38" height="30"/>
<text x="82" y="257" font-family="ui-monospace,Menlo,monospace" font-size="15">best_fit()</text>
<!-- Model -->
<line x1="226" y1="176" x2="256" y2="176" stroke="currentColor" stroke-width="2" marker-end="url(#b2x-ar)"/>
<rect x="262" y="76" width="220" height="200" rx="8" fill="var(--panel)"/>
<path d="M280 226 C 310 226 318 124 345 124 C 372 124 380 226 410 226" fill="none" stroke="var(--a)" stroke-width="3"/>
<path d="M330 226 C 360 226 368 134 393 134 C 418 134 428 226 462 226" fill="none" stroke="var(--b)" stroke-width="3"/>
<line x1="280" y1="226" x2="466" y2="226" stroke="var(--line)" stroke-width="1.5"/>
<text x="318" y="248" text-anchor="middle" font-weight="600">μA, σA</text>
<text x="428" y="248" text-anchor="middle" font-weight="600">μB, σB</text>
<text x="372" y="270" text-anchor="middle" font-size="16">shared tails ν</text>
<text x="372" y="104" text-anchor="middle" font-size="16" style="fill:var(--soft)">priors on μA, δ, σ, ν</text>
<!-- Sampler -->
<line x1="488" y1="176" x2="506" y2="176" stroke="currentColor" stroke-width="2" marker-end="url(#b2x-ar)"/>
<rect x="512" y="76" width="200" height="200" rx="8" fill="var(--panel)"/>
<image href="data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjIwMyAz
NTcgMzM4IDMzOCIgd2lkdGg9IjMzOCIgaGVpZ2h0PSIzMzgiPgogIDxjaXJjbGUgY3g9IjM3
MiIgY3k9IjUyNiIgcj0iMTY2LjUiIGZpbGw9IiNGMkU1QkQiIC8+CiAgPHBhdGggc3R5bGU9
ImZpbGw6IzNFOEVCQztmaWxsLW9wYWNpdHk6MTtzdHJva2U6bm9uZSIgZD0iTTM3Mi4wMzIg
MzU5LjUxYy05Mi4wNTEgMC0xNjYuNjU3IDc0LjYzNi0xNjYuNjU3IDE2Ni42ODcgMCA0My40
NzIgMTYuNjQ4IDgzLjA0OSA0My45MDcgMTEyLjcxOCAyMC4yMDEtNi4xMjIgNDAuNjAzLTEx
LjgxNyA1Ny4yMTgtMTYuMTU2IDQ4LjA2Mi0xMi41NTEgMTMwLjMzNy0zMy43NjUgMTQyLjIy
LTYwLjUtMy4zNDMgOS4yODMtMTQuNSAzNC4xNTYtMTQuNSAzNC4xNTYtMTUuMjI1IDE0Ljg1
My04NC40MTYgMzEuMzI3LTEyOS45NyA0MC4wOTQtMTQuNTMyIDIuNzk3LTMxLjExOSA2LjAz
LTQ3LjkzNyA5LjU5NCAyOS45NzUgMjguOTMgNzAuNzY0IDQ2Ljc1IDExNS43MTkgNDYuNzUg
OTIuMDUgMCAxNjYuNjg3LTc0LjYwNiAxNjYuNjg3LTE2Ni42NTYgMC0yNy4zMjgtNi41OTMt
NTMuMTE2LTE4LjI1LTc1Ljg3NS0zMC4wNzYgNC44NTItMTI0Ljk2MyAyMi4wNzYtMTQ5LjI4
MSAyNy41NjItMjYuODM5IDYuMDU1LTgwLjgyNiAxNy4wNi05MS41OTQgMzUuNjI1IDYuNjg0
LTE3LjA4IDI2Ljg3NS02MS44MTIgMjYuODc1LTYxLjgxMiAxNC40ODItMjMuNzY1IDc4LjU5
Mi00MC43NjYgMTIzLjMxMy01My4xMjUgMTAuNDMtMi44ODMgMjIuODktNi40MjEgMzYtMTAu
MjE5LTI2LjcxLTE4LjIwMy01OC45OS0yOC44NDQtOTMuNzUtMjguODQ0eiIvPgogIDxwYXRo
IHN0eWxlPSJmaWxsOiMwNTI3NDQ7ZmlsbC1vcGFjaXR5OjE7c3Ryb2tlOm5vbmUiIGQ9Ik0y
NzkuNDYxIDUxNC4xMjZjLTIuOTk3IDEzLjk4NiA0MS45MDYgMjcuNTMgODIuMzkyIDQwLjMz
OSA0MC40ODYgMTIuODA5IDU3LjUzMyAxOS43MyA2Ny40NjUgMjYuMTAzIDE2LjEtNy43IDE5
Ljc5LTE5LjIxNiAxOS43OS0xOS4yMTYgNC40OTUtMTcuNzMxLTM1Ljg2Ni00MC40MDMtNjIu
NzgtNTAuMzQ1LTI2LjkxNi05Ljk0Mi0zMi45NDQtMTQuNzItNTIuNDY2LTI0LjMxNS01MS4z
OTMgMTMuNjAyLTU0LjQgMjcuNDM0LTU0LjQgMjcuNDM0eiIvPgo8L3N2Zz4K" x="582" y="88" width="60" height="60"/>
<polyline points="528,190 540,182 552,196 564,178 576,188 588,174 600,192 612,184 624,198 636,180 648,190 660,176 672,194 684,186 696,190" fill="none" stroke="var(--b)" stroke-width="1.6"/>
<polyline points="528,214 540,206 552,220 564,204 576,216 588,200 600,212 612,208 624,222 636,204 648,214 660,206 672,218 684,210 696,214" fill="none" stroke="var(--b)" stroke-width="1.6" opacity=".7"/>
<polyline points="528,238 540,232 552,244 564,228 576,240 588,230 600,242 612,232 624,246 636,230 648,238 660,232 672,244 684,234 696,238" fill="none" stroke="var(--b)" stroke-width="1.6" opacity=".45"/>
<text x="612" y="168" text-anchor="middle">trace of each chain</text>
<text x="612" y="266" text-anchor="middle" font-size="15" style="fill:var(--soft)">R-hat, ESS, divergences</text>
<!-- Posterior -->
<line x1="718" y1="176" x2="736" y2="176" stroke="currentColor" stroke-width="2" marker-end="url(#b2x-ar)"/>
<rect x="742" y="76" width="240" height="200" rx="8" fill="var(--panel)"/>
<rect x="770" y="96" width="44" height="140" fill="var(--rope)" opacity=".22"/>
<text x="792" y="114" text-anchor="middle" font-size="14">ROPE</text>
<path d="M776 236 C 820 236 836 126 880 126 C 924 126 940 236 970 236 Z" fill="var(--b)" opacity=".25"/>
<path d="M776 236 C 820 236 836 126 880 126 C 924 126 940 236 970 236" fill="none" stroke="var(--b)" stroke-width="2.4"/>
<line x1="760" y1="236" x2="972" y2="236" stroke="var(--line)" stroke-width="1.5"/>
<line x1="823" y1="250" x2="938" y2="250" stroke="currentColor" stroke-width="5" stroke-linecap="round"/>
<text x="880" y="270" text-anchor="middle">95% HDI</text>
<text x="792" y="254" text-anchor="middle" font-size="14">0</text>
<!-- Decision -->
<line x1="988" y1="176" x2="1004" y2="176" stroke="currentColor" stroke-width="2" marker-end="url(#b2x-ar)"/>
<g>
<rect x="1010" y="76" width="172" height="40" rx="20" fill="var(--b)" fill-opacity=".25" stroke="var(--b)" stroke-width="2"/><text x="1096" y="101" text-anchor="middle" font-weight="600">B is better</text>
<rect x="1010" y="126" width="172" height="40" rx="20" fill="none" stroke="var(--rope)" stroke-width="2"/><text x="1096" y="151" text-anchor="middle">equivalent</text>
<rect x="1010" y="176" width="172" height="40" rx="20" fill="none" stroke="var(--rope)" stroke-width="2"/><text x="1096" y="201" text-anchor="middle">B is worse</text>
<rect x="1010" y="226" width="172" height="40" rx="20" fill="none" stroke="var(--rope)" stroke-width="2" stroke-dasharray="5 4"/><text x="1096" y="251" text-anchor="middle">no decision yet</text>
</g>
</g>
</svg>
</div>
<figcaption>The path of one call to <code>best_fit()</code> followed by <code>best_decide()</code>. R prepares the rows and reads the draws; Stan computes the log density and its gradient in C++. The decision needs more than 95% of the draws in one zone: below the ROPE, inside it, or above it. In this sketch most of the distribution lies above the ROPE, so B is better. Dots and curves are sketches, not data. HDI is the highest density interval: the shortest interval that holds 95% of the draws. ROPE is the region of practical equivalence, the differences too small to matter. Somebody who knows the subject has to set it.</figcaption>
</figure>
</div>
</div>
<div class="band" id="b2x-model">
<div class="wrap">
<div class="two">
<div>
<h2>Five parameters describe two groups</h2>
<p>Each group has its own centre μ and its own spread σ. Both share ν, the degrees of freedom of the t distribution. With ν near 1 the tails are heavy, and a far point moves the centre little; when ν passes about 30 the t distribution is almost normal (Kruschke, 2013). The model never assumes the two groups have equal spread.</p>
<p>best2 places its default prior on the difference δ = μB − μA itself, so that a belief about the size of effects has a parameter to sit on. The priors apply to the standardized outcome: the rows minus the mean of all rows, divided by their SD. A prior of Normal(0, 2.5) on δ then says that differences beyond 5 SD are rare. The <code>"classic"</code> preset keeps the nearly flat priors of the original BEST.</p>
</div>
<div>
<h3 style="margin-top:8px">Default and classic priors</h3>
<div class="scroll">
<table class="stack">
<thead><tr><th>Parameter</th><th>best2 default</th><th>Classic BEST</th></tr></thead>
<tbody>
<tr><td>Centre of A, μA</td><td>Normal(0, 1)</td><td>Normal(0, 1000)</td></tr>
<tr><td>Difference δ</td><td>Normal(0, 2.5)</td><td>from μB ~ Normal(0, 1000)</td></tr>
<tr><td>Spreads σA, σB</td><td>Half-normal(0, 2.5)</td><td>Uniform(0.001, 1000)</td></tr>
<tr><td>Normality ν</td><td>1 + Exponential(mean 29)</td><td>1 + Exponential(mean 29)</td></tr>
</tbody></table>
</div>
<p class="note" style="margin-top:10px">All on the standardized scale. Source: <code>best_priors()</code> and <code>inst/stan/student.stan</code>.</p>
</div>
</div>
<figure style="max-width:760px;margin:32px auto 0">
<svg viewBox="0 0 560 470" role="img" aria-label="Model diagram: priors on mu A, delta, sigma A, sigma B and nu feed two t distributions, one per group, which generate the rows of each group.">
<defs><marker id="b2x-ar2" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M0 0L10 5L0 10z" fill="currentColor"/></marker></defs>
<g font-size="13">
<g id="b2x-priorIcons"></g>
<!-- arrows from priors -->
<g stroke="currentColor" stroke-width="1.6" fill="none" marker-end="url(#b2x-ar2)">
<path d="M60 126 L110 276"/><path d="M168 126 L140 276"/>
<path d="M168 126 L346 188"/><path d="M394 126 L394 166"/>
<path d="M280 126 L190 276"/><path d="M280 126 L370 276"/>
<path d="M394 210 L410 276"/><path d="M500 126 L462 276"/>
</g>
<rect x="334" y="168" width="120" height="40" rx="20" fill="var(--bg)" stroke="var(--b)" stroke-width="2"/>
<text x="394" y="193" text-anchor="middle" font-weight="600">μB = μA + δ</text>
<!-- likelihoods -->
<rect x="40" y="282" width="210" height="92" rx="8" fill="var(--panel)"/>
<rect x="320" y="282" width="210" height="92" rx="8" fill="var(--panel)"/>
<path d="M62 356 C 98 356 108 296 145 296 C 182 296 192 356 228 356" fill="none" stroke="var(--a)" stroke-width="3"/>
<path d="M342 356 C 378 356 388 300 425 300 C 462 300 472 356 508 356" fill="none" stroke="var(--b)" stroke-width="3"/>
<text x="145" y="392" text-anchor="middle">rows of A ~ t(ν, μA, σA)</text>
<text x="425" y="392" text-anchor="middle">rows of B ~ t(ν, μB, σB)</text>
<g id="b2x-dataDots"></g>
</g>
</svg>
<figcaption>The model as a diagram, after Kruschke (2013). Top row, the priors on the standardized scale: each icon is the shape of its density. Arrows point from a parameter to the distribution that uses it. Bottom, the observed rows of each group, which the two t distributions are fitted to.</figcaption>
</figure>
</div>
</div>
<div class="band" id="b2x-choose">
<div class="wrap">
<h2>The ROPE needs an expert in the subject</h2>
<p>Choosing the ROPE is not trivial. It says which differences are too small to matter, and that depends on their consequences, which the rows can't tell. We recommend that a subject-matter expert sets it: the physician for a blood pressure, the owner of the product for a checkout time. The analyst helps to put it in the units of the outcome. Set it before anybody sees the results, and report the reason with the limits (Kruschke, 2021).</p>
<p>The choice can change the decision. In the simulator below, before you draw new rows, set a true difference of 3 points and 200 rows per group. A ROPE of ±2 points gives “B is better”, and one of ±8 gives “Practically equivalent”.</p>
<p><code>best_rope()</code> prepares candidates to discuss with the expert, from a cost, a relative margin or past experiments. Its last candidate, 0.1 SD, is a convention for when nobody can say what a difference is worth (Kruschke, 2018, p. 276).</p>
</div>
</div>
<div class="band" id="b2x-try">
<div class="wrap">
<h2>Run the model on simulated data</h2>
<p>Move a control and the page draws a new sample, fits the model again, and runs Welch's t-test on the same rows. The outcome is a score with SD 15, so a difference of 6 points is 0.4 SD.</p>
<div class="lab">
<label for="b2x-eff">True difference, B minus A <output id="b2x-effo">6 points</output><input type="range" id="b2x-eff" min="-10" max="15" step="1" value="6"></label>
<label for="b2x-n">Rows per group <output id="b2x-no">25</output><input type="range" id="b2x-n" min="4" max="200" step="1" value="25"></label>
<label for="b2x-rope">ROPE, half-width <output id="b2x-ropeo">±2 points</output><input type="range" id="b2x-rope" min="0" max="8" step="0.5" value="2"></label>
<label for="b2x-shape">Shape of the rows<select id="b2x-shape"><option value="normal">Normal</option><option value="heavy">Heavy tails (t with 3 df)</option><option value="out">Normal, two far rows in B</option></select></label>
<label for="b2x-again">Sample<button id="b2x-again" type="button">Draw new rows</button></label>
<div class="note" id="b2x-status" aria-live="polite" style="align-self:end">Fitting…</div>
</div>
<div class="sim">
<div class="card">
<h3>Where the difference lies</h3>
<svg id="b2x-post" height="330" role="img" aria-label="Posterior of the difference with the 95% HDI, the ROPE, the Welch 95% confidence interval and the true difference."></svg>
<p class="note" style="margin:6px 0 0">Bars: draws of μB − μA from the posterior. Grey band: the ROPE. Thick line under the axis: the 95% HDI. Grey line under it: Welch's 95% confidence interval. Dashed line: the true difference used to simulate the rows.</p>
<h3 style="margin-top:18px">The rows</h3>
<svg id="b2x-rows" height="120" role="img" aria-label="The simulated rows of each group, with their means."></svg>
<p class="note" style="margin:6px 0 0">One dot per row, jittered up and down. Ticks: the mean of each group.</p>
</div>
<div class="card">
<h3>Share of draws in each zone</h3>
<div id="b2x-zones"></div>
<p class="note">Dashed line: the 95% threshold of best2's default rule (Schwaferts &amp; Augustin, 2020).</p>
<div class="verdict" id="b2x-verdict">…</div>
<div class="figs" id="b2x-figs"></div>
<p class="note">The page runs a Metropolis sampler with best2's default priors, 4 chains of 1,500 draws after 600 of warm-up. best2 itself runs Stan's NUTS sampler (Hoffman &amp; Gelman, 2014), so its numbers differ a little from these. The rows are simulated.</p>
</div>
</div>
</div>
</div>
<div class="band" id="b2x-contrast">
<div class="wrap">
<h2>Two questions about the same rows</h2>
<p>The t-test fixes the difference at zero and asks how unusual the observed t would be over imagined repeats of the study. best2 fixes the observed rows and asks how probable each difference is. Both charts below use the sample from the simulator above.</p>
<div class="two" style="margin-bottom:28px">
<figure class="card">
<h3>t-test: the data against a difference of zero</h3>
<svg id="b2x-null" height="230" role="img" aria-label="The t distribution under the null hypothesis with the observed t and the two tail areas that make the p-value."></svg>
<figcaption>Curve: the distribution of t if the true difference were zero, with Welch's degrees of freedom. Shaded tails, in grey: the share of that distribution at least as far from zero as the observed t, which is the two-sided p-value (Welch, 1947).</figcaption>
</figure>
<figure class="card">
<h3>best2: plausible differences given the data</h3>
<svg id="b2x-upd" height="230" role="img" aria-label="The prior on the difference, nearly flat at this scale, and the posterior after the data."></svg>
<figcaption>Dashed curve: the default prior on the difference, Normal(0, 2.5 SD), nearly flat at this scale. Solid curve: the posterior, the prior updated by the rows. Grey band: the ROPE.</figcaption>
</figure>
</div>
<div class="scroll">
<table class="stack">
<thead><tr><th style="width:18%">Topic</th><th>Welch t-test and p-value</th><th>BEST in best2</th></tr></thead>
<tbody>
<tr><td>What is random</td><td>The data, over repeats of the study. The difference is a fixed unknown.</td><td>The difference, described by a probability distribution. The data are what was observed.</td></tr>
<tr><td>Headline number</td><td>p, the probability under a zero difference of a t at least this far from zero. It is no probability that the null is true (Wasserstein &amp; Lazar, 2016).</td><td>The posterior probability that the difference lies below, inside or above the ROPE.</td></tr>
<tr><td>Interval</td><td>95% confidence interval: the procedure covers the true value in 95% of repeats.</td><td>95% HDI: the shortest interval holding 95% of the posterior.</td></tr>
<tr><td>No meaningful difference</td><td>A large p does not show it. Equivalence needs its own test, such as two one-sided tests (Schuirmann, 1987).</td><td>More than 95% of the draws inside the ROPE is a decision for practical equivalence.</td></tr>
<tr><td>Far rows</td><td>The means and SDs move with them, and the interval widens.</td><td>A small ν gives them less weight, and the posterior of ν reports how heavy the tails are.</td></tr>
<tr><td>Inputs besides the rows</td><td>The level α, usually 0.05.</td><td>Priors and a ROPE. Priors matter most with few rows.</td></tr>
<tr><td>Computation</td><td>A closed formula.</td><td>Markov chain Monte Carlo, seconds per fit, with checks of convergence (R-hat, ESS).</td></tr>
<tr><td>Spread and shape</td><td>Tests the means only.</td><td>Also gives the difference in spreads, the effect size and the normality ν.</td></tr>
</tbody></table>
</div>
<p style="margin-top:18px">The two often agree. With many rows and a weak prior, the 95% HDI and the Welch interval nearly coincide: set 200 rows per group in the simulator to see it. They part most with few rows, where the prior counts, and with far rows, which the t likelihood weighs less.</p>
</div>
</div>
<div class="band peek" id="b2x-peek">
<div class="wrap">
<h2>Reading results every day raises the error under either school</h2>
<p>A change at the edge of the ROPE should not ship. In best2's monitoring study, with the same 95% rule read once at the end, it shipped in 4.9% of tests. Read every day for 20 days, it shipped in 21.3%. A plan with fixed looks keeps the rate down, and so do the two rules built for daily reading: a Bayes factor and the frequentist mixture sequential test (Johari et al., 2017).</p>
<div id="b2x-peekbars" style="max-width:980px"></div>
<p class="note">Share of tests that shipped a change exactly at the ROPE limit (0.1 SD). 1,000 rows per arm over 20 days, 20,000 simulated tests per row; Monte Carlo SE at most 0.3 points. Source: <code>validation/monitoring.R</code>.</p>
</div>
</div>
<div class="band foot">
<div class="wrap">
<h2>Sources</h2>
<ol>
<li>Kruschke, J. K. (2013). Bayesian estimation supersedes the t test. <i>Journal of Experimental Psychology: General, 142</i>(2), 573–603. doi:10.1037/a0029146</li>
<li>Kruschke, J. K. (2018). Rejecting or accepting parameter values in Bayesian estimation. <i>Advances in Methods and Practices in Psychological Science, 1</i>(2), 270–280. doi:10.1177/2515245918771304</li>
<li>Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. <i>Nature Human Behaviour, 5</i>(10), 1282–1291. doi:10.1038/s41562-021-01177-7</li>
<li>Schwaferts, P., &amp; Augustin, T. (2020). <i>Bayesian decisions using regions of practical equivalence (ROPE): Foundations</i> (Technical Report No. 235). Department of Statistics, LMU Munich.</li>
<li>Hoffman, M. D., &amp; Gelman, A. (2014). The No-U-Turn sampler. <i>Journal of Machine Learning Research, 15</i>, 1593–1623.</li>
<li>Welch, B. L. (1947). The generalization of Student's problem when several different population variances are involved. <i>Biometrika, 34</i>(1–2), 28–35.</li>
<li>Wasserstein, R. L., &amp; Lazar, N. A. (2016). The ASA statement on p-values: Context, process, and purpose. <i>The American Statistician, 70</i>(2), 129–133. doi:10.1080/00031305.2016.1154108</li>
<li>Schuirmann, D. J. (1987). A comparison of the two one-sided tests procedure and the power approach for assessing the equivalence of average bioavailability. <i>Journal of Pharmacokinetics and Biopharmaceutics, 15</i>(6), 657–680.</li>
<li>Johari, R., Koomen, P., Pekelis, L., &amp; Walsh, D. (2017). Peeking at A/B tests: Why it matters, and what to do about it. <i>Proceedings of KDD 2017</i>, 1517–1525.</li>
</ol>
<div class="logos">
<img src="data:image/png;base64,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
INPUqOKI3BsUX4vZGZ5PoJr4fDcs+y6wGf5v/vGxfGlaNSccAqfb8bpiTjQpWva4avkKr4+x
jB/nV0xDRzFPO2rWrMXW0WPQWuZ+yWegxMZEwZzguoS23LmgBHfn8pwPlS/T7IvX1yZg4vPd
PN4/bugk6FPS1BuQB3SJnRDvRa+GvxZ1xYsrzSqOKPxEbGJw9zupeO8Hz74wp3YrxcrctRiS
EBwNUUaaK7Eydy1u7OzZ48ilq82Y81GyyqOS9+Iq+VUIBlOSqvEryzbLbl/xznRF47Xs9/5R
sWTwLzExpsm/pvEXdzjw47gJOPDwP1SNo5QV794mu93dOeEvvUm+9cxSNytz1Db7ww54ZY1n
X5jRfUch5YpZiOrSW+VRecaQ2hMpV8xCrIdPL97+IQEz301VeVThIyITg9vf7IiN+9w35Dkz
sQIrc9diYqo6hVH8dU3nMqzMXYtBce6bOn3zcyxmfRC4Xylvr5e/CcYlZ6kanzvsLrdFGXSI
NipbSKn1qH+/ppv3ePbK6PeSLpjgV0w55W+9g21jzoezLXSWI0cb9TDoXb9KkzsnlBCfLN+9
fpkHtTzUcv/7HbB6l/uVV7qUdKRcMQsxfUYKGJX3jD0GIuWKWTD2dF8h9YeSaNz5FiUHnoi4
xODRj1Ow9YB8GV4A+DJnHeZk7hYwIv893Xsnvhiyzu1+a3bHYMHXqnfV/h9Lv5V/MhNjUbdT
W225/N/juo/l30f7xM/37hVffOn1MfFnDvcrZnu43Y6t547FsVdeVfyzRfjezVyD2pPqTvCM
MctXPHRXz0MNC1dYsG6P+6Qg+bL7kHjWNQJG5L/YQeORcvkDbvfbvD8a//hXYJ+ehoKISgzW
7DLh6x3yk356meqxMnctdCy0KjfqJSdW5q5FulF+DsT7G+Ox9aD7xEhJy9bJP640xnZQNb6t
tVZ2uylanbLL3tDGxf3h/zftCnxSuu+e+7DtvHGAM7Suhd9z13nR1qLu60FjnPwvVE8qgCpp
c6kR722Qr8CoiUtGyhWzwDTBM3HZI0xCyhWzYOjWT3a3FTtjsW6vOi3cw0VEJQazPpT/AipM
K8GCvq6Lo4SCl/pvxa1d98vuc/sycUvy3lkvfxOKT5W/iP3V1lQlu33tR3eoGt9TsYP+WOu/
tawsQCMBWg8fxtbRY1Bf7HrJXShZ+9EM2e3uzhF/xaf2ld3u7hpR0p1vy1/7pv5jYBk7RdBo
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
CFHhfwGZgmLJfsFmjgAAAABJRU5ErkJggg==" alt="best2 logo">
<img src="data:image/svg+xml;base64,PCEtLQpDb3B5cmlnaHQgKEMpIDIwMTUtMjAxNiBUaGUgUiBGb3VuZGF0aW9uCgpZb3UgY2Fu
IGRpc3RyaWJ1dGUgdGhpcyBsb2dvIHVuZGVyIHRoZSB0ZXJtcyBvZiB0aGUgQ3JlYXRpdmUK
Q29tbW9ucyBBdHRyaWJ1dGlvbi1TaGFyZUFsaWtlIDQuMCBJbnRlcm5hdGlvbmFsIGxpY2Vu
c2UgKENDLUJZLVNBCjQuMCkgb3IgKGF0IHlvdXIgb3B0aW9uKSB0aGUgR05VIEdlbmVyYWwg
UHVibGljIExpY2Vuc2UgdmVyc2lvbiAyCihHUEwtMikuCgpUaGlzIHByb2dyYW0gaXMgZGlz
dHJpYnV0ZWQgaW4gdGhlIGhvcGUgdGhhdCBpdCB3aWxsIGJlIHVzZWZ1bCwKYnV0IFdJVEhP
VVQgQU5ZIFdBUlJBTlRZOyB3aXRob3V0IGV2ZW4gdGhlIGltcGxpZWQgd2FycmFudHkgb2YK
TUVSQ0hBTlRBQklMSVRZIG9yIEZJVE5FU1MgRk9SIEEgUEFSVElDVUxBUiBQVVJQT1NFLiAg
CgpZb3Ugc2hvdWxkIGhhdmUgcmVjZWl2ZWQgYSBjb3B5IG9mIHRoZSBHTlUgR2VuZXJhbCBQ
dWJsaWMgTGljZW5zZQphbG9uZyB3aXRoIHRoaXMgcHJvZ3JhbTsgaWYgbm90LCBhIGNvcHkg
aXMgYXZhaWxhYmxlIGF0Cmh0dHBzOi8vd3d3LlItcHJvamVjdC5vcmcvTGljZW5zZXMvCgpU
aGUgdGV4dCBvZiB0aGUgQ0MgQlktU0EgNC4wIGxpY2Vuc2UgaXMgYXZhaWxhYmxlIGF0Cmh0
dHBzOi8vY3JlYXRpdmVjb21tb25zLm9yZy9saWNlbnNlcy9ieS1zYS80LjAvCi0tPgo8c3Zn
IHhtbG5zPSJodHRwOi8vd3d3LnczLm9yZy8yMDAwL3N2ZyIgeG1sbnM6eGxpbms9Imh0dHA6
Ly93d3cudzMub3JnLzE5OTkveGxpbmsiIHByZXNlcnZlQXNwZWN0UmF0aW89InhNaWRZTWlk
IiB3aWR0aD0iNzI0IiBoZWlnaHQ9IjU2MSIgdmlld0JveD0iMCAwIDcyNCA1NjEiPgogIDxk
ZWZzPgogICAgPGxpbmVhckdyYWRpZW50IGlkPSJncmFkaWVudEZpbGwtMSIgeDE9IjAiIHgy
PSIxIiB5MT0iMCIgeTI9IjEiIGdyYWRpZW50VW5pdHM9Im9iamVjdEJvdW5kaW5nQm94IiBz
cHJlYWRNZXRob2Q9InBhZCI+CiAgICAgIDxzdG9wIG9mZnNldD0iMCIgc3RvcC1jb2xvcj0i
cmdiKDIwMywyMDYsMjA4KSIgc3RvcC1vcGFjaXR5PSIxIi8+CiAgICAgIDxzdG9wIG9mZnNl
dD0iMSIgc3RvcC1jb2xvcj0icmdiKDEzMiwxMzEsMTM5KSIgc3RvcC1vcGFjaXR5PSIxIi8+
CiAgICA8L2xpbmVhckdyYWRpZW50PgogICAgPGxpbmVhckdyYWRpZW50IGlkPSJncmFkaWVu
dEZpbGwtMiIgeDE9IjAiIHgyPSIxIiB5MT0iMCIgeTI9IjEiIGdyYWRpZW50VW5pdHM9Im9i
amVjdEJvdW5kaW5nQm94IiBzcHJlYWRNZXRob2Q9InBhZCI+CiAgICAgIDxzdG9wIG9mZnNl
dD0iMCIgc3RvcC1jb2xvcj0icmdiKDM5LDEwOSwxOTUpIiBzdG9wLW9wYWNpdHk9IjEiLz4K
ICAgICAgPHN0b3Agb2Zmc2V0PSIxIiBzdG9wLWNvbG9yPSJyZ2IoMjIsOTIsMTcwKSIgc3Rv
cC1vcGFjaXR5PSIxIi8+CiAgICA8L2xpbmVhckdyYWRpZW50PgogIDwvZGVmcz4KICA8cGF0
aCBkPSJNMzYxLjQ1Myw0ODUuOTM3IEMxNjIuMzI5LDQ4NS45MzcgMC45MDYsMzc3LjgyOCAw
LjkwNiwyNDQuNDY5IEMwLjkwNiwxMTEuMTA5IDE2Mi4zMjksMy4wMDAgMzYxLjQ1MywzLjAw
MCBDNTYwLjU3OCwzLjAwMCA3MjIuMDAwLDExMS4xMDkgNzIyLjAwMCwyNDQuNDY5IEM3MjIu
MDAwLDM3Ny44MjggNTYwLjU3OCw0ODUuOTM3IDM2MS40NTMsNDg1LjkzNyBaTTQxNi42NDEs
OTcuNDA2IEMyNjUuMjg5LDk3LjQwNiAxNDIuNTk0LDE3MS4zMTQgMTQyLjU5NCwyNjIuNDg0
IEMxNDIuNTk0LDM1My42NTQgMjY1LjI4OSw0MjcuNTYyIDQxNi42NDEsNDI3LjU2MiBDNTY3
Ljk5Miw0MjcuNTYyIDY3OS42ODcsMzc3LjAzMyA2NzkuNjg3LDI2Mi40ODQgQzY3OS42ODcs
MTQ3Ljk3MSA1NjcuOTkyLDk3LjQwNiA0MTYuNjQxLDk3LjQwNiBaIiBmaWxsPSJ1cmwoI2dy
YWRpZW50RmlsbC0xKSIgZmlsbC1ydWxlPSJldmVub2RkIi8+CiAgPHBhdGggZD0iTTU1MC4w
MDAsMzc3LjAwMCBDNTUwLjAwMCwzNzcuMDAwIDU3MS44MjIsMzgzLjU4NSA1ODQuNTAwLDM5
MC4wMDAgQzU4OC44OTksMzkyLjIyNiA1OTYuNTEwLDM5Ni42NjggNjAyLjAwMCw0MDIuNTAw
IEM2MDcuMzc4LDQwOC4yMTIgNjEwLjAwMCw0MTQuMDAwIDYxMC4wMDAsNDE0LjAwMCBMNjk2
LjAwMCw1NTkuMDAwIEw1NTcuMDAwLDU1OS4wNjIgTDQ5Mi4wMDAsNDM3LjAwMCBDNDkyLjAw
MCw0MzcuMDAwIDQ3OC42OTAsNDE0LjEzMSA0NzAuNTAwLDQwNy41MDAgQzQ2My42NjgsNDAx
Ljk2OSA0NjAuNzU1LDQwMC4wMDAgNDU0LjAwMCw0MDAuMDAwIEM0NDkuMjk4LDQwMC4wMDAg
NDIwLjk3NCw0MDAuMDAwIDQyMC45NzQsNDAwLjAwMCBMNDIxLjAwMCw1NTguOTc0IEwyOTgu
MDAwLDU1OS4wMjYgTDI5OC4wMDAsMTUyLjkzOCBMNTQ1LjAwMCwxNTIuOTM4IEM1NDUuMDAw
LDE1Mi45MzggNjU3LjUwMCwxNTQuOTY3IDY1Ny41MDAsMjYyLjAwMCBDNjU3LjUwMCwzNjku
MDMzIDU1MC4wMDAsMzc3LjAwMCA1NTAuMDAwLDM3Ny4wMDAgWk00OTYuNTAwLDI0MS4wMjQg
TDQyMi4wMzcsMjQwLjk3NiBMNDIyLjAwMCwzMTAuMDI2IEw0OTYuNTAwLDMxMC4wMDIgQzQ5
Ni41MDAsMzEwLjAwMiA1MzEuMDAwLDMwOS44OTUgNTMxLjAwMCwyNzQuODc3IEM1MzEuMDAw
LDIzOS4xNTUgNDk2LjUwMCwyNDEuMDI0IDQ5Ni41MDAsMjQxLjAyNCBaIiBmaWxsPSJ1cmwo
I2dyYWRpZW50RmlsbC0yKSIgZmlsbC1ydWxlPSJldmVub2RkIi8+Cjwvc3ZnPgo=" alt="R logo">
<img src="data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjIwMyAz
NTcgMzM4IDMzOCIgd2lkdGg9IjMzOCIgaGVpZ2h0PSIzMzgiPgogIDxjaXJjbGUgY3g9IjM3
MiIgY3k9IjUyNiIgcj0iMTY2LjUiIGZpbGw9IiNGMkU1QkQiIC8+CiAgPHBhdGggc3R5bGU9
ImZpbGw6IzNFOEVCQztmaWxsLW9wYWNpdHk6MTtzdHJva2U6bm9uZSIgZD0iTTM3Mi4wMzIg
MzU5LjUxYy05Mi4wNTEgMC0xNjYuNjU3IDc0LjYzNi0xNjYuNjU3IDE2Ni42ODcgMCA0My40
NzIgMTYuNjQ4IDgzLjA0OSA0My45MDcgMTEyLjcxOCAyMC4yMDEtNi4xMjIgNDAuNjAzLTEx
LjgxNyA1Ny4yMTgtMTYuMTU2IDQ4LjA2Mi0xMi41NTEgMTMwLjMzNy0zMy43NjUgMTQyLjIy
LTYwLjUtMy4zNDMgOS4yODMtMTQuNSAzNC4xNTYtMTQuNSAzNC4xNTYtMTUuMjI1IDE0Ljg1
My04NC40MTYgMzEuMzI3LTEyOS45NyA0MC4wOTQtMTQuNTMyIDIuNzk3LTMxLjExOSA2LjAz
LTQ3LjkzNyA5LjU5NCAyOS45NzUgMjguOTMgNzAuNzY0IDQ2Ljc1IDExNS43MTkgNDYuNzUg
OTIuMDUgMCAxNjYuNjg3LTc0LjYwNiAxNjYuNjg3LTE2Ni42NTYgMC0yNy4zMjgtNi41OTMt
NTMuMTE2LTE4LjI1LTc1Ljg3NS0zMC4wNzYgNC44NTItMTI0Ljk2MyAyMi4wNzYtMTQ5LjI4
MSAyNy41NjItMjYuODM5IDYuMDU1LTgwLjgyNiAxNy4wNi05MS41OTQgMzUuNjI1IDYuNjg0
LTE3LjA4IDI2Ljg3NS02MS44MTIgMjYuODc1LTYxLjgxMiAxNC40ODItMjMuNzY1IDc4LjU5
Mi00MC43NjYgMTIzLjMxMy01My4xMjUgMTAuNDMtMi44ODMgMjIuODktNi40MjEgMzYtMTAu
MjE5LTI2LjcxLTE4LjIwMy01OC45OS0yOC44NDQtOTMuNzUtMjguODQ0eiIvPgogIDxwYXRo
IHN0eWxlPSJmaWxsOiMwNTI3NDQ7ZmlsbC1vcGFjaXR5OjE7c3Ryb2tlOm5vbmUiIGQ9Ik0y
NzkuNDYxIDUxNC4xMjZjLTIuOTk3IDEzLjk4NiA0MS45MDYgMjcuNTMgODIuMzkyIDQwLjMz
OSA0MC40ODYgMTIuODA5IDU3LjUzMyAxOS43MyA2Ny40NjUgMjYuMTAzIDE2LjEtNy43IDE5
Ljc5LTE5LjIxNiAxOS43OS0xOS4yMTYgNC40OTUtMTcuNzMxLTM1Ljg2Ni00MC40MDMtNjIu
NzgtNTAuMzQ1LTI2LjkxNi05Ljk0Mi0zMi45NDQtMTQuNzItNTIuNDY2LTI0LjMxNS01MS4z
OTMgMTMuNjAyLTU0LjQgMjcuNDM0LTU0LjQgMjcuNDM0eiIvPgo8L3N2Zz4K" alt="Stan logo">
</div>
<p class="note" style="color:inherit">R logo © 2016 The R Foundation, used unchanged under <a href="https://creativecommons.org/licenses/by-sa/4.0/">CC-BY-SA 4.0</a>. The Stan name and logo are registered trademarks of NumFOCUS, used here to refer to Stan as <a href="https://mc-stan.org/about/">mc-stan.org/about</a> permits; this page is not endorsed by the Stan project. best2 by José Pablo Barrantes.</p>
</div>
</div>
<script>
(function () {
"use strict";
const $ = id => document.getElementById("b2x-" + id);
const NS = "http://www.w3.org/2000/svg";
// Random numbers with a seed (mulberry32), normals by Box-Muller.
function rng(seed) {
  let a = seed >>> 0;
  const u = () => {
    a = (a + 0x6D2B79F5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
  const z = () => Math.sqrt(-2 * Math.log(u() + 1e-12)) * Math.cos(2 * Math.PI * u());
  return {u, z};
}
const mean = x => x.reduce((s, v) => s + v, 0) / x.length;
const vari = x => { const m = mean(x); return x.reduce((s, v) => s + (v - m) * (v - m), 0) / (x.length - 1); };
// Log gamma, Lanczos approximation with g = 7.
const LC = [0.99999999999980993, 676.5203681218851, -1259.1392167224028, 771.32342877765313,
  -176.61502916214059, 12.507343278686905, -0.13857109526572012, 9.9843695780195716e-6, 1.5056327351493116e-7];
function lgamma(x) {
  if (x < 0.5) return Math.log(Math.PI / Math.abs(Math.sin(Math.PI * x))) - lgamma(1 - x);
  x -= 1;
  let a = LC[0];
  const t = x + 7.5;
  for (let i = 1; i < 9; i++) a += LC[i] / (x + i);
  return 0.5 * Math.log(2 * Math.PI) + (x + 0.5) * Math.log(t) - t + Math.log(a);
}
// Regularized incomplete beta by continued fraction.
function betacf(a, b, x) {
  let c = 1, d = 1 - (a + b) * x / (a + 1);
  if (Math.abs(d) < 1e-300) d = 1e-300;
  d = 1 / d;
  let h = d;
  for (let m = 1; m <= 300; m++) {
    const m2 = 2 * m;
    let aa = m * (b - m) * x / ((a + m2 - 1) * (a + m2));
    d = 1 + aa * d; if (Math.abs(d) < 1e-300) d = 1e-300;
    c = 1 + aa / c; if (Math.abs(c) < 1e-300) c = 1e-300;
    d = 1 / d; h *= d * c;
    aa = -(a + m) * (a + b + m) * x / ((a + m2) * (a + m2 + 1));
    d = 1 + aa * d; if (Math.abs(d) < 1e-300) d = 1e-300;
    c = 1 + aa / c; if (Math.abs(c) < 1e-300) c = 1e-300;
    d = 1 / d;
    const del = d * c;
    h *= del;
    if (Math.abs(del - 1) < 1e-12) break;
  }
  return h;
}
function ibeta(x, a, b) {
  if (x <= 0) return 0;
  if (x >= 1) return 1;
  const bt = Math.exp(lgamma(a + b) - lgamma(a) - lgamma(b) + a * Math.log(x) + b * Math.log(1 - x));
  if (x < (a + 1) / (a + b + 2)) return bt * betacf(a, b, x) / a;
  return 1 - bt * betacf(b, a, 1 - x) / b;
}
// Two-sided p of t with df degrees of freedom, and the quantile by bisection.
const ptwo = (t, df) => ibeta(df / (df + t * t), df / 2, 0.5);
function qt(p, df) {
  let lo = 0, hi = 1000;
  for (let i = 0; i < 100; i++) {
    const mid = (lo + hi) / 2;
    if (ptwo(mid, df) / 2 > 1 - p) lo = mid; else hi = mid;
  }
  return (lo + hi) / 2;
}
const tdens = (t, df) => Math.exp(lgamma((df + 1) / 2) - lgamma(df / 2) - 0.5 * Math.log(df * Math.PI) - (df + 1) / 2 * Math.log1p(t * t / df));
function welch(a, b) {
  const va = vari(a) / a.length, vb = vari(b) / b.length;
  const se = Math.sqrt(va + vb);
  const diff = mean(b) - mean(a);
  const t = diff / se;
  const df = (va + vb) ** 2 / (va * va / (a.length - 1) + vb * vb / (b.length - 1));
  const q = qt(0.975, df);
  return {diff, se, t, df, p: ptwo(t, df), lo: diff - q * se, hi: diff + q * se};
}
// The best2 default model on the standardized outcome, sampled by
// Metropolis within Gibbs with step sizes tuned in the warm-up.
// Parameters: mu_A, delta, log sigma_A, log sigma_B, log(nu - 1).
function fitBest(a, b, seed) {
  const all = a.concat(b);
  const m = mean(all), s = Math.sqrt(vari(all));
  const za = a.map(v => (v - m) / s), zb = b.map(v => (v - m) / s);
  const ll = (z, mu, sig, nu) => {
    let acc = 0;
    for (let i = 0; i < z.length; i++) {
      const r = (z[i] - mu) / sig;
      acc += Math.log1p(r * r / nu);
    }
    return z.length * (lgamma((nu + 1) / 2) - lgamma(nu / 2) - 0.5 * Math.log(nu * Math.PI) - Math.log(sig)) - (nu + 1) / 2 * acc;
  };
  const prior = p => {
    const sa = Math.exp(p[2]), sb = Math.exp(p[3]), n1 = Math.exp(p[4]);
    const ve = 2 * 2.5 * 2.5, vs = 2 * 2.5 * 2.5;
    return -0.5 * p[0] * p[0] - p[1] * p[1] / ve - (sa * sa + sb * sb) / vs + p[2] + p[3] - n1 / 29 + p[4];
  };
  const llA = p => ll(za, p[0], Math.exp(p[2]), 1 + Math.exp(p[4]));
  const llB = p => ll(zb, p[0] + p[1], Math.exp(p[3]), 1 + Math.exp(p[4]));
  // Which likelihood terms each parameter touches: 1 = A, 2 = B, 3 = both.
  const touch = [3, 2, 1, 2, 3];
  const chains = 4, warm = 600, keep = 1500;
  const r = rng(seed * 7919 + 17);
  const out = {delta: [], nu: [], chains: []};
  for (let c = 0; c < chains; c++) {
    let p = [mean(za) + 0.1 * r.z(), mean(zb) - mean(za) + 0.1 * r.z(),
      Math.log(Math.sqrt(vari(za))) + 0.1 * r.z(), Math.log(Math.sqrt(vari(zb))) + 0.1 * r.z(), Math.log(28) + 0.5 * r.z()];
    let la = llA(p), lb = llB(p), lp = prior(p);
    const step = [1.2 / Math.sqrt(za.length), 1.6 / Math.sqrt(Math.min(za.length, zb.length)),
      0.8 / Math.sqrt(za.length), 0.8 / Math.sqrt(zb.length), 0.9];
    const acc = [0, 0, 0, 0, 0];
    const trace = [];
    for (let it = 0; it < warm + keep; it++) {
      for (let j = 0; j < 5; j++) {
        const q = p.slice();
        q[j] += step[j] * r.z();
        const na = touch[j] & 1 ? llA(q) : la;
        const nb = touch[j] & 2 ? llB(q) : lb;
        const nq = prior(q);
        if (Math.log(r.u()) < na + nb + nq - la - lb - lp) {
          p = q; la = na; lb = nb; lp = nq; acc[j]++;
        }
      }
      if (it < warm && (it + 1) % 25 === 0) {
        for (let j = 0; j < 5; j++) {
          step[j] *= Math.exp(2 * (acc[j] / 25 - 0.44));
          acc[j] = 0;
        }
      }
      if (it >= warm) {
        out.delta.push(p[1] * s);
        out.nu.push(1 + Math.exp(p[4]));
        trace.push(p[1] * s);
      }
    }
    out.chains.push(trace);
  }
  out.rhat = splitRhat(out.chains);
  out.scale = s;
  return out;
}
function splitRhat(chains) {
  const seqs = [];
  for (const c of chains) {
    const h = Math.floor(c.length / 2);
    seqs.push(c.slice(0, h), c.slice(h, 2 * h));
  }
  const n = seqs[0].length, ms = seqs.map(mean), vs = seqs.map(vari);
  const W = mean(vs), B = n * vari(ms);
  return Math.sqrt(((n - 1) / n * W + B / n) / W);
}
function hdi(x, mass) {
  const s = x.slice().sort((u, v) => u - v);
  const k = Math.floor(mass * s.length);
  let best = 0;
  for (let i = 1; i + k < s.length; i++) if (s[i + k] - s[i] < s[best + k] - s[best]) best = i;
  return [s[best], s[best + k]];
}
const quant = (x, q) => { const s = x.slice().sort((u, v) => u - v); return s[Math.min(s.length - 1, Math.floor(q * s.length))]; };
function simulate(n, diff, shape, seed) {
  const r = rng(seed);
  const draw = mu => {
    let z = r.z();
    if (shape === "heavy") {
      const chi = r.z() ** 2 + r.z() ** 2 + r.z() ** 2;
      z = z / Math.sqrt(chi / 3) / Math.sqrt(3);
    }
    return mu + 15 * z;
  };
  const a = Array.from({length: n}, () => draw(100));
  const b = Array.from({length: n}, () => draw(100 + diff));
  if (shape === "out") { b[0] = 100 + diff - 70; b[1] = 100 + diff - 62; }
  return {a, b};
}
// Formatting.
const f1 = v => (Math.abs(v) < 0.05 ? 0 : v).toFixed(1).replace("-", "−");
const pct = v => (100 * v < 0.1 ? "<0.1" : (100 * v).toFixed(1)) + "%";
const pval = p => p < 0.001 ? "< 0.001" : p.toFixed(3);
function el(tag, attrs, text) {
  const e = document.createElementNS(NS, tag);
  for (const k in attrs) e.setAttribute(k, attrs[k]);
  if (text != null) e.textContent = text;
  return e;
}
// Hero sketch dots and model diagram icons, drawn once.
{
  const r = rng(11);
  const gA = $("dotsA"), gB = $("dotsB");
  const inBox = x => Math.min(208, Math.max(32, x));
  for (let i = 0; i < 22; i++) {
    gA.appendChild(el("circle", {cx: inBox(120 + 30 * r.z()), cy: 132 + 18 * r.u(), r: 4.2, opacity: 0.85}));
    gB.appendChild(el("circle", {cx: inBox(162 + 30 * r.z()), cy: 212 + 18 * r.u(), r: 4.2, opacity: 0.85}));
  }
  const icons = [
    {x: 60, name: "σA", law: "Half-normal(0, 2.5)", kind: "half", w: 1.6},
    {x: 168, name: "μA", law: "Normal(0, 1)", kind: "bell", w: 1},
    {x: 280, name: "ν", law: "1 + Exp(mean 29)", kind: "exp", w: 1},
    {x: 394, name: "δ", law: "Normal(0, 2.5)", kind: "bell", w: 1.6},
    {x: 500, name: "σB", law: "Half-normal(0, 2.5)", kind: "half", w: 1.6}
  ];
  const g = $("priorIcons");
  for (const ic of icons) {
    g.appendChild(el("rect", {x: ic.x - 50, y: 22, width: 100, height: 62, rx: 8, fill: "var(--panel)"}));
    let d = "";
    for (let k = 0; k <= 40; k++) {
      const u = k / 40;
      let y;
      if (ic.kind === "bell") y = Math.exp(-0.5 * ((u - 0.5) * 6 / ic.w) ** 2);
      else if (ic.kind === "half") y = Math.exp(-0.5 * (u * 3) ** 2);
      else y = Math.exp(-u * 4);
      d += (k ? "L" : "M") + (ic.x - 40 + 80 * u).toFixed(1) + " " + (76 - 44 * y).toFixed(1);
    }
    g.appendChild(el("path", {d, fill: "none", stroke: "currentColor", "stroke-width": 2}));
    g.appendChild(el("text", {x: ic.x, y: 102, "text-anchor": "middle", "font-weight": 600}, ic.name));
    g.appendChild(el("text", {x: ic.x, y: 118, "text-anchor": "middle", "font-size": 12}, ic.law));
  }
  const dd = $("dataDots");
  for (let i = 0; i < 26; i++) {
    dd.appendChild(el("circle", {cx: 145 + 26 * r.z(), cy: 414 + 34 * r.u(), r: 3.6, fill: "var(--a)", opacity: 0.85}));
    dd.appendChild(el("circle", {cx: 425 + 26 * r.z(), cy: 414 + 34 * r.u(), r: 3.6, fill: "var(--b)", opacity: 0.85}));
  }
}
// Peeking bars from inst/validation/monitoring.csv, filled in by the article.
{
  const rows = [
    ["One look at day 20", "the 95% rule of best_decide()", 0.0490, false],
    ["Every day, stop at the first decision", "the same rule, read 20 times", 0.2128, true],
    ["Plan with 4 looks", "best_looks(4), O'Brien-Fleming spending", 0.0230, false],
    ["Bayes factor, every day", "best_looks(type = \"bayes_factor\")", 0.0077, false],
    ["mSPRT, every day", "frequentist, Johari et al. (2017)", 0.0077, false]
  ];
  const top = Math.max(...rows.map(row => row[2]));
  $("peekbars").innerHTML = rows.map(([w, s, v, hi]) =>
    `<div class="row"><div class="who">${w}<small>${s}</small></div><div><div class="bar${hi ? " hi" : ""}" style="width:calc((100% - 4em) * ${(v / top).toFixed(3)})"><span>${(100 * v).toFixed(1).replace(/\.0$/, "")}%</span></div></div></div>`).join("");
}
let state = null;
function drawPost() {
  if (!state) return;
  const svg = $("post");
  const W = svg.clientWidth || 600, H = 330;
  svg.setAttribute("viewBox", `0 0 ${W} ${H}`);
  svg.replaceChildren();
  const {fit, w, rope, truth, hd} = state;
  const lo = Math.min(quant(fit.delta, 0.002), w.lo, -rope, truth, hd[0]);
  const hi = Math.max(quant(fit.delta, 0.998), w.hi, rope, truth, hd[1]);
  const pad = 0.08 * (hi - lo);
  const x0 = lo - pad, x1 = hi + pad;
  const L = 16, R = W - 16, top = 26, base = 210;
  const X = v => L + (v - x0) / (x1 - x0) * (R - L);
  // ROPE band
  svg.appendChild(el("rect", {x: X(-rope), y: top - 14, width: Math.max(1, X(rope) - X(-rope)), height: base - top + 14, fill: "var(--rope)", opacity: 0.22}));
  svg.appendChild(el("text", {x: X(0), y: top - 2, "text-anchor": "middle", "font-size": 12.5}, rope > 0 ? `ROPE ±${rope}` : "no ROPE"));
  // histogram
  const nb = 56, bins = new Array(nb).fill(0), bw = (x1 - x0) / nb;
  for (const v of fit.delta) { const k = Math.floor((v - x0) / bw); if (k >= 0 && k < nb) bins[k]++; }
  const mx = Math.max(...bins);
  bins.forEach((c, k) => {
    if (!c) return;
    const h = (base - top - 12) * c / mx;
    svg.appendChild(el("rect", {x: X(x0 + k * bw) + 1, y: base - h, width: Math.max(1, X(x0 + bw) - X(x0) - 2), height: h, rx: 1.5, fill: "var(--b)", opacity: 0.6}));
  });
  svg.appendChild(el("line", {x1: L, x2: R, y1: base, y2: base, stroke: "var(--line)", "stroke-width": 1.5}));
  // axis ticks
  const span = x1 - x0, stepT = [1, 2, 5, 10, 20, 50].find(s => span / s <= 9) || 100;
  for (let t = Math.ceil(x0 / stepT) * stepT; t <= x1; t += stepT) {
    svg.appendChild(el("line", {x1: X(t), x2: X(t), y1: base, y2: base + 5, stroke: "var(--soft)"}));
    svg.appendChild(el("text", {x: X(t), y: base + 19, "text-anchor": "middle", "font-size": 12, style: "fill:var(--soft)"}, f1(t).replace(".0", "")));
  }
  // truth
  svg.appendChild(el("line", {x1: X(truth), x2: X(truth), y1: top + 4, y2: 318, stroke: "var(--ink)", "stroke-width": 2, "stroke-dasharray": "5 4"}));
  const ta = X(truth) > W * 0.75 ? "end" : "start";
  svg.appendChild(el("text", {x: X(truth) + (ta === "end" ? -6 : 6), y: top + 14, "text-anchor": ta, "font-size": 12.5, class: "halo"}, `true ${f1(truth).replace(".0", "")}`));
  // intervals
  const iv = (a, b, y, color, label) => {
    svg.appendChild(el("line", {x1: X(a), x2: X(b), y1: y, y2: y, stroke: color, "stroke-width": 5, "stroke-linecap": "round"}));
    const mid = (X(a) + X(b)) / 2;
    const anchor = mid < W * 0.3 ? "start" : mid > W * 0.7 ? "end" : "middle";
    const tx = anchor === "start" ? X(a) : anchor === "end" ? X(b) : mid;
    svg.appendChild(el("text", {x: tx, y: y - 9, "text-anchor": anchor, "font-size": 13, class: "halo"}, label));
  };
  iv(hd[0], hd[1], 262, "var(--ink)", `95% HDI, best2 model: ${f1(hd[0])} to ${f1(hd[1])}`);
  iv(w.lo, w.hi, 312, "var(--rope)", `95% CI, Welch t-test: ${f1(w.lo)} to ${f1(w.hi)}`);
}
function drawRows() {
  if (!state) return;
  const svg = $("rows");
  const W = svg.clientWidth || 600, H = 120;
  svg.setAttribute("viewBox", `0 0 ${W} ${H}`);
  svg.replaceChildren();
  const {a, b} = state.data;
  const all = a.concat(b);
  const lo = Math.min(...all), hi = Math.max(...all), pad = 0.04 * (hi - lo);
  const L = 92, R = W - 12;
  const X = v => L + (v - lo + pad) / (hi - lo + 2 * pad) * (R - L);
  const r = rng(5);
  [[a, 30, "var(--a)", "A, reference"], [b, 80, "var(--b)", "B, treatment"]].forEach(([x, y, col, name]) => {
    svg.appendChild(el("text", {x: 0, y: y + 4, "font-size": 13, "font-weight": 600}, name));
    for (const v of x) svg.appendChild(el("circle", {cx: X(v), cy: y + 12 * (r.u() - 0.5), r: x.length > 100 ? 2.6 : 3.8, fill: col, opacity: 0.75}));
    const m = mean(x);
    svg.appendChild(el("line", {x1: X(m), x2: X(m), y1: y - 16, y2: y + 16, stroke: "var(--ink)", "stroke-width": 2.5}));
  });
}
function drawNull() {
  if (!state) return;
  const svg = $("null");
  const W = svg.clientWidth || 400, H = 230;
  svg.setAttribute("viewBox", `0 0 ${W} ${H}`);
  svg.replaceChildren();
  const {t, df, p} = state.w;
  const at = Math.abs(t);
  const lim = Math.max(4, Math.min(at + 1.2, 12));
  const L = 12, R = W - 12, base = 180, top = 34;
  const X = v => L + (v + lim) / (2 * lim) * (R - L);
  const peak = tdens(0, df);
  const Y = d => base - (base - top) * d / peak;
  let d = "", left = "", right = "";
  for (let k = 0; k <= 200; k++) {
    const v = -lim + 2 * lim * k / 200, y = Y(tdens(v, df));
    d += (k ? "L" : "M") + X(v).toFixed(1) + " " + y.toFixed(1);
    if (v <= -at) left += (left ? "L" : `M${X(-lim).toFixed(1)} ${base}L`) + X(v).toFixed(1) + " " + y.toFixed(1);
    if (v >= at) right += (right ? "L" : `M${X(v).toFixed(1)} ${base}L`) + X(v).toFixed(1) + " " + y.toFixed(1);
  }
  if (left) svg.appendChild(el("path", {d: left + `L${X(-at).toFixed(1)} ${base}Z`, fill: "var(--rope)", opacity: 0.55}));
  if (right) svg.appendChild(el("path", {d: right + `L${X(lim).toFixed(1)} ${base}Z`, fill: "var(--rope)", opacity: 0.55}));
  svg.appendChild(el("path", {d, fill: "none", stroke: "var(--ink)", "stroke-width": 2}));
  svg.appendChild(el("line", {x1: L, x2: R, y1: base, y2: base, stroke: "var(--line)", "stroke-width": 1.5}));
  for (let v = -Math.floor(lim); v <= lim; v += lim > 6 ? 2 : 1) {
    svg.appendChild(el("text", {x: X(v), y: base + 18, "text-anchor": "middle", "font-size": 12, style: "fill:var(--soft)"}, String(v).replace("-", "−")));
  }
  if (at <= lim) {
    svg.appendChild(el("line", {x1: X(t), x2: X(t), y1: top - 8, y2: base, stroke: "var(--ink)", "stroke-width": 2, "stroke-dasharray": "5 4"}));
    svg.appendChild(el("text", {x: X(t) + (t > 0 ? -6 : 6), y: top - 12, "text-anchor": t > 0 ? "end" : "start", "font-size": 13}, `observed t = ${t.toFixed(2).replace("-", "−")}`));
  } else {
    svg.appendChild(el("text", {x: R, y: top - 12, "text-anchor": "end", "font-size": 13}, `observed t = ${t.toFixed(1)}, off the chart`));
  }
  svg.appendChild(el("text", {x: X(0), y: base + 40, "text-anchor": "middle", "font-size": 13.5, "font-weight": 600}, `shaded tails: p = ${pval(p)}, df = ${df.toFixed(1)}`));
}
function drawUpd() {
  if (!state) return;
  const svg = $("upd");
  const W = svg.clientWidth || 400, H = 230;
  svg.setAttribute("viewBox", `0 0 ${W} ${H}`);
  svg.replaceChildren();
  const {fit, rope} = state;
  const m = mean(fit.delta), sd = Math.sqrt(vari(fit.delta));
  const lim = Math.max(Math.abs(m) + 4.5 * sd, 2.2 * rope, 3);
  const L = 12, R = W - 12, base = 180, top = 30;
  const X = v => L + (v + lim) / (2 * lim) * (R - L);
  // posterior density by a kernel estimate
  const bw = 1.06 * sd * fit.delta.length ** -0.2;
  const grid = Array.from({length: 121}, (_, k) => -lim + 2 * lim * k / 120);
  const sub = fit.delta.filter((_, i) => i % 3 === 0);
  const dens = grid.map(g => sub.reduce((s, v) => s + Math.exp(-0.5 * ((g - v) / bw) ** 2), 0) / (sub.length * bw * Math.sqrt(2 * Math.PI)));
  const ps = 2.5 * fit.scale;
  const prior = grid.map(g => Math.exp(-0.5 * (g / ps) ** 2) / (ps * Math.sqrt(2 * Math.PI)));
  const peak = Math.max(...dens);
  const Y = d => base - (base - top) * d / peak;
  svg.appendChild(el("rect", {x: X(-rope), y: top - 6, width: Math.max(1, X(rope) - X(-rope)), height: base - top + 6, fill: "var(--rope)", opacity: 0.22}));
  const path = ys => ys.map((y, k) => (k ? "L" : "M") + X(grid[k]).toFixed(1) + " " + Y(y).toFixed(1)).join("");
  svg.appendChild(el("path", {d: path(dens) + `L${X(lim)} ${base}L${X(-lim)} ${base}Z`, fill: "var(--b)", opacity: 0.25}));
  svg.appendChild(el("path", {d: path(dens), fill: "none", stroke: "var(--b)", "stroke-width": 2.4}));
  svg.appendChild(el("path", {d: path(prior), fill: "none", stroke: "var(--soft)", "stroke-width": 2, "stroke-dasharray": "6 5"}));
  svg.appendChild(el("line", {x1: L, x2: R, y1: base, y2: base, stroke: "var(--line)", "stroke-width": 1.5}));
  const stepT = [1, 2, 5, 10, 20, 50].find(s => 2 * lim / s <= 8) || 100;
  for (let t = Math.ceil(-lim / stepT) * stepT; t <= lim; t += stepT) {
    svg.appendChild(el("text", {x: X(t), y: base + 18, "text-anchor": "middle", "font-size": 12, style: "fill:var(--soft)"}, String(t).replace("-", "−")));
  }
  // The label goes beside the curve, on the side away from zero.
  const right = m >= 0, high = grid.filter((_, k) => dens[k] > 0.6 * peak);
  const beside = right ? X(high[high.length - 1]) + 12 : X(high[0]) - 12;
  svg.appendChild(el("text", {x: beside, y: Y(0.6 * peak), "text-anchor": right ? "start" : "end", "font-size": 13}, "posterior"));
  svg.appendChild(el("text", {x: right ? R : L, y: Y(prior[right ? 120 : 0]) - 8, "text-anchor": right ? "end" : "start", "font-size": 13}, "prior"));
  svg.appendChild(el("text", {x: X(0), y: base + 40, "text-anchor": "middle", "font-size": 13.5, "font-weight": 600}, "difference B − A, points"));
}
function drawSide() {
  const {fit, rope, w} = state;
  const n = fit.delta.length;
  const below = fit.delta.filter(v => v < -rope).length / n;
  const above = fit.delta.filter(v => v > rope).length / n;
  const inside = 1 - below - above;
  const rows = [["Below the ROPE", below, "var(--a)"], ["Inside the ROPE", inside, "var(--rope)"], ["Above the ROPE", above, "var(--b)"]];
  $("zones").innerHTML = rows.map(([l, v, c]) =>
    `<div class="zone"><span>${l}</span><div class="track"><i style="width:${(100 * v).toFixed(1)}%;background:${c}"></i><em></em></div><b>${pct(v)}</b></div>`).join("");
  let verdict = "No decision yet";
  if (above > 0.95) verdict = "B is better";
  else if (below > 0.95) verdict = "B is worse";
  else if (inside > 0.95) verdict = "Practically equivalent";
  $("verdict").textContent = verdict;
  const nuMed = quant(fit.nu, 0.5);
  const figs = [
    [`${f1(mean(fit.delta))}`, "posterior mean of B − A"],
    [pct(fit.delta.filter(v => v > 0).length / n), "draws with B above A"],
    [pval(w.p), "Welch p-value"],
    [nuMed > 100 ? "> 100" : nuMed.toFixed(0), "median ν, normality"]
  ];
  $("figs").innerHTML = figs.map(([v, l]) => `<div class="fig"><b>${v}</b><span>${l}</span></div>`).join("");
}
function drawAll() { drawPost(); drawRows(); drawNull(); drawUpd(); }
let seed = 3, timer = null;
function run() {
  const diff = +$("eff").value, n = +$("n").value, rope = +$("rope").value, shape = $("shape").value;
  $("effo").textContent = `${diff > 0 ? "+" : ""}${String(diff).replace("-", "−")} points`;
  $("no").textContent = n;
  $("ropeo").textContent = `±${rope} points`;
  $("status").textContent = "Fitting…";
  clearTimeout(timer);
  timer = setTimeout(() => {
    const t0 = performance.now();
    const data = simulate(n, diff, shape, seed);
    const fit = fitBest(data.a, data.b, seed);
    const w = welch(data.a, data.b);
    state = {data, fit, w, rope, truth: diff, hd: hdi(fit.delta, 0.95)};
    drawAll();
    drawSide();
    $("status").textContent = `${fit.delta.length.toLocaleString("en")} draws in ${Math.round(performance.now() - t0)} ms; split R-hat of B − A ${fit.rhat.toFixed(3)}.`;
  }, 60);
}
for (const id of ["eff", "n", "rope", "shape"]) $(id).addEventListener("input", run);
$("again").addEventListener("click", () => { seed += 1; run(); });
const ro = new ResizeObserver(() => drawAll());
for (const id of ["post", "rows", "null", "upd"]) ro.observe($(id));
run();
})();
</script>
</div>

## Installation

``` r
install.packages("best2",
  repos = c("https://jospablo777.r-universe.dev", "https://cloud.r-project.org")
)
```

This brings best2 already compiled for Windows and macOS from
[R-universe](https://jospablo777.r-universe.dev/best2), which rebuilds
it after every change, so there is nothing else to install. To get it
from GitHub:

``` r
pak::pak("jospablo777/best2")
```

best2 runs on Linux, macOS and Windows. On every change, R CMD check
runs on Linux (Ubuntu on x86-64 with R 4.2 to R-devel, and on ARM64),
macOS and Windows.

Installing from GitHub, or on Linux, compiles the package's Stan models
once, so you need a C++ toolchain:

- **Linux:** a C++ compiler and GNU make, for example
  `sudo apt install build-essential` on Debian and Ubuntu, or
  `sudo dnf install gcc-c++ make` on Fedora. pak installs the
  dependencies as binaries where it can, and
  `pak::pkg_sysreqs("jospablo777/best2")` lists the system libraries
  they need on your distribution.
- **macOS:** the Xcode command line tools (`xcode-select --install`).
- **Windows:** Rtools for your version of R.

The compilation takes a few minutes and up to about 5 GB of memory (2 to
3 minutes and 5.1 GB on Ubuntu 26.04 for ARM64), so a machine with less
memory needs swap.

## Compare two groups

`smart_drug` holds the fictitious IQ scores of 47 people who took a drug
and 42 who took a placebo, the example of Kruschke (2013). We take
differences under one IQ point as too small to matter:

``` r
library(best2)

iq_fit <- best_fit(smart_drug, iq, group, rope = 1, seed = 1)
iq_fit
#> iq: drug minus placebo
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric.
#> 
#>   1.02  95% HDI [0.15, 1.86]
#> 
#>   drug higher with probability 99%
#>   Inside +/-1 (too small to matter): 49%
#>   Higher by more than 1: 51%
#>   Lower by more than 1: <1%
#> 
#> placebo: 42 rows, drug: 47 rows. Student-t model, default priors. Another seed
#> would move the limits by about 0.044.
```

The drug group scores higher with 99% probability, by about one point,
and that point may or may not be large enough to matter: the two are
about equally likely. A *t* test on the same data gives p = 0.11, which
says nothing about the size of the difference. The chart shows it, next
to the people behind it:

``` r
autoplot(iq_fit, type = "estimation")
```

<picture>
<source media="(prefers-color-scheme: dark)" srcset="man/figures/README-estimation-dark.png">
<img src="man/figures/README-estimation-light.png" alt="IQ scores of the placebo and drug groups, next to the posterior of their difference" width="100%">
</picture>

`best_effects()` gives the size of the difference in other units, such
as a standardized effect size and the probability that a random person
of one group scores above a random person of the other. The same code
compares three or more groups with a reference, or one group with a
fixed value.

## Run an A/B test

`checkout` holds checkout times from a simulated test of a new page.
Shorter is better, and differences under a quarter of a minute are too
small to matter.

``` r
fit <- best_fit(
  checkout, minutes, arm,
  covariates = minutes_before,
  rope = 0.25,
  better = "lower",
  seed = 1
)
fit
#> minutes: new minus old, adjusted for minutes_before
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric, at equal covariates, for
#> the population that the rows come from.
#> 
#>   -0.38  95% HDI [-0.51, -0.26]
#> 
#>   Without covariates: -0.42 [-0.68, -0.18]
#>   Covariates explain 36% of the outcome variance: the difference has 70% of its unadjusted variance, worth 1.44 times the rows.
#> 
#>   new lower with probability >99%
#>   Inside +/-0.25 (too small to matter): 2%
#>   Higher by more than 0.25: <1%
#>   Lower by more than 0.25: 98%
#> 
#> old: 800 rows, new: 800 rows. Student-t model, default priors. Another seed
#> would move the limits by about 0.0049.
```

The checkout time in the week before the test is a covariate: it narrows
the interval to about half of the unadjusted one, which the print shows
next to it.

``` r
best_decide(fit)
#> ✔ new is lower than old by more than 0.25 (probability 98%).
#> The 95% HDI is 0.027 ROPE widths beyond the limit (new - old).
#> Estimates the difference in centers, the location of a Student-t distribution,
#> which are the means only if the values are symmetric, at equal covariates, for
#> the population that the rows come from.
#> This rule is for one analysis, at a size chosen before the data. Deciding again
#> as data arrive needs a plan: best_plan() and best_monitor().
#> 
#> # A tibble: 1 × 16
#>   contrast  rule  rope_lower rope_upper p_lower p_inside p_higher decision
#>   <chr>     <chr>      <dbl>      <dbl>   <dbl>    <dbl>    <dbl> <chr>   
#> 1 new - old rope       -0.25       0.25   0.982   0.0177        0 better  
#> # ℹ 8 more variables: loss_treatment <dbl>, loss_reference <dbl>,
#> #   skeptical <chr>, skeptical_p <dbl>, lower <dbl>, upper <dbl>,
#> #   rope_distance <dbl>, at_edge <lgl>
```

``` r
autoplot(fit, type = "overview")
```

<picture>
<source media="(prefers-color-scheme: dark)" srcset="man/figures/README-overview-dark.png">
<img src="man/figures/README-overview-light.png" alt="Overview of the effect of the new checkout page" width="100%">
</picture>

`best_effects()` gives the percent lift, standardized effect sizes and
the probability that a random user of one page is faster than a random
user of the other. `autoplot()` draws fifteen charts; `type = "dots"`
shows the result as 20 equally likely outcomes, which most readers
estimate more precisely than a density.

## Before, during and after a test

We wrote best2 to cover a test from start to end, with the checks we
want at each step. Every function answers a question:

<picture>
<source media="(prefers-color-scheme: dark)" srcset="man/figures/map-dark.png">
<img src="man/figures/map-light.png" alt="Map of best2: questions before the data, while they arrive, at the end and after many tests, with the functions that answer each one" width="100%">
</picture>

In more detail, with the studies behind each one:

- **Before:** `best_aa()` runs simulated A/A tests on your historical
  data to see if the metric behaves when nothing changes (Mitchell et
  al., 2020; Sherman & Singh, 2021), and `best_metric()` tries caps and
  a log scale on a heavy-tailed metric and recommends the least
  aggressive version that passes, fixed before the test because caps
  chosen after seeing the result raise false positives (André, 2022).
  `best_plan()` fixes the ROPE, the size, the looks, the cap and the
  priors, reports the error rates of the plan, and takes several
  treatments. `best_power()` says how often a test of that size finds
  the effect, or picks the best of several treatments, and
  `best_simulate()` draws experiments whose answer is known, to practise
  on.
- **During:** `best_check_data()` tests the arm sizes for a sample ratio
  mismatch (Fabijan et al., 2019), units that switched arms, triggered
  units and covariate balance, with the false discovery rate controlled
  across checks (Benjamini & Hochberg, 1995), before any effect is read;
  `best_aggregate()` turns event logs into one row per user, for the
  delta method (Deng et al., 2018). `best_monitor()` applies the plan at
  each look, with spending boundaries (Lan & DeMets, 1983) or a Bayes
  factor rule that allows looks at any time (Schultzberg & Frånberg,
  2026; Ville, 1939). `best_predictive_success()` says how the test is
  likely to end (Zaidi et al., 2025), `best_more_data()` what more rows
  are worth (Raiffa & Schlaifer, 1961; Feit & Berman, 2019), and
  `best_exposure()` whether the effect is a first impression or stays
  (Hohnhold et al., 2015; Sadeghi et al., 2022).
- **After:** `best_decide()` for one metric, with the ROPE decision rule
  (Kruschke, 2018), and `best_decide_metrics()` for success metrics and
  guardrails (Schultzberg et al., 2024); `best_pairs()` and
  `best_rank()` for more than two groups (Gelman et al., 2012);
  `best_impact()` for the total that the change brings (Deng & Hu,
  2015); `best_assumptions()` for what the result takes for granted,
  with a test of repeated users (Deng et al., 2018); `best_check()` for
  the fit, with convergence diagnostics (Vehtari et al., 2021), prior
  sensitivity (Kallioinen et al., 2024) and influence of single rows
  (Vehtari et al., 2017); `best_check_stability()` for effects that fade
  (Cochran, 1954; Higgins & Thompson, 2002); `best_placebo()` for two
  periods of the same series, repeated at earlier dates where nothing
  happened (Bertrand et al., 2004); `best_frequentist()` for the
  classical tests next to the posterior (Welch, 1947; Yuen, 1974; Lin,
  2013; Schuirmann, 1987); `best_ratio()` for ratio metrics such as
  revenue per session (Deng et al., 2018); `best_uptake()` for the
  effect on those who used what was offered (Angrist et al., 1996);
  `best_price()` for the price that earns the most per visitor (Dunson &
  Neelon, 2003; Koenker & Gu, 2026); `best_bayes_factor()`,
  `best_quantile_effects()` (Rousselet et al., 2017) and
  `best_false_positive_risk()` (Wacholder et al., 2004; Kohavi et
  al., 2022) for the questions that come next;
  `best_check_interference()` (Saveski et al., 2017),
  `best_check_interaction()` (Jeng, 2023) and `best_check_overlap()` for
  users who affect each other and tests that run together.
- **Across tests:** `best_registry_add()` keeps every result,
  `best_shrink()` learns what effects to expect (Azevedo et al., 2019;
  Efron, 2016; Koenker & Gu, 2026) and pools the standard errors of
  small tests (Smyth, 2004), `best_impact()` adds up what a year of
  launches brought without the winner's curse (Laird & Louis, 1987),
  `best_calibrate()` checks its predictions against follow-ups (Romano
  et al., 2019), `best_threshold_sweep()` shows how strict the launch
  bar should be, and `best_quality()` scores each test's design,
  execution and decision (Mueller, 2024).

## Compared with BEST

best2 succeeds the `BEST` package by John Kruschke and Mike Meredith,
archived on CRAN in 2023. Rest in peace, `BEST`: he was number one.
best2 reproduces its posterior when its priors are requested
(`best_priors("classic")`), and adds:

|  | BEST | best2 |
|----|----|----|
| Sampler | JAGS, a separate installation | Stan, compiled with the package |
| Time for 89 rows | 24.7 s | 0.3 s |
| One million rows per group | not practical | about 2 s |
| More than half of the values are equal, as zeros in revenue | the interval collapses, without a warning (`vignette("large-samples")`) | refused, with the name of the family to use |
| Groups | two | two or more, ranked and in pairs, or one against a value |
| Outcomes | measured | measured, means of values of any shape (Lin, 2013), conversions (Gronau et al., 2021), counts per unit or per exposure (negative binomial; Simpson et al., 2017; Müller, 2013), skewed positive (lognormal), zeros and positive values (hurdle), time to an event with censoring, compared by restricted mean survival time (Hjort, 1990; Royston & Parmar, 2013), ratio metrics (Deng et al., 2018), ratings compared by their order (Chechile, 2020) |
| Covariates | none | one slope per group, as CUPED does (Deng et al., 2013; Lin, 2013), also for conversions and counts |
| Decision | HDI and ROPE | ROPE rule with stated costs (Kruschke, 2018; Koenker & Gu, 2026), HDI rule on request, Bayes factors (Schultzberg & Frånberg, 2026), several metrics with guardrails (Schultzberg et al., 2024), a warning when the same test is decided again |
| Checks | posterior predictive plot | `best_check()`: convergence (Vehtari et al., 2021), predictive statistics (Gabry et al., 2019), influence, prior sensitivity (Kallioinen et al., 2024), agreement with classical tests; checks of the data, of the metric and of stability over time; shift (Rousselet et al., 2017) and PIT charts (Säilynoja et al., 2025) |
| Reporting | none | `best_report()` writes the items of the Bayesian analysis reporting guidelines (Kruschke, 2021) |
| Planning | power by simulation | ROPE candidates, plans with interim looks (Lan & DeMets, 1983) or looks at any time (Schultzberg & Frånberg, 2026), CUPED, monitoring with actions, power with looks, Type S and M errors (Gelman & Carlin, 2014), predictive probability of success (Zaidi et al., 2025), shrinkage across tests (Koenker & Gu, 2026) |
| Evidence | the paper | exact posteriors, agreement with BEST, and the error rates of every method on simulated experiments with a known truth (`vignette("inference-tests")`) |
| Output | lists and base graphics | tibbles, `broom` methods, `ggplot2` charts, JSON for pipelines, SQL that aggregates in the database, a registry of results |

## Learn more

- [`vignette("best2")`](https://jospablo777.github.io/best2/articles/best2.html)
  walks through one analysis from question to chart.
- [`vignette("ab-testing")`](https://jospablo777.github.io/best2/articles/ab-testing.html)
  checks the metric, plans, monitors and decides an A/B test.
- [`vignette("penguins")`](https://jospablo777.github.io/best2/articles/penguins.html)
  compares the Palmer penguins: sexes, species, a trap with islands and
  birds caught in pairs.
- [`vignette("reading-results")`](https://jospablo777.github.io/best2/articles/reading-results.html)
  reads a result: what each verdict means, surprising wins, many
  metrics, interference.
- [`vignette("many-groups")`](https://jospablo777.github.io/best2/articles/many-groups.html)
  compares more than two groups: which is the best, which differ, and
  how much of the lead is luck.
- [`vignette("comparing-models")`](https://jospablo777.github.io/best2/articles/comparing-models.html)
  compares machine learning models on the same test items, and says
  where best2 is not the tool.
- [`vignette("good-practices")`](https://jospablo777.github.io/best2/articles/good-practices.html)
  shows with charts what to do and what not to do: pitfalls, patterns,
  anti-patterns and a checklist.
- [`vignette("troubled-test")`](https://jospablo777.github.io/best2/articles/troubled-test.html)
  is an exercise: a test that looked great, and the three problems
  behind it.
- [`vignette("when-to-trust")`](https://jospablo777.github.io/best2/articles/when-to-trust.html)
  is a map of what you can trust, what can fool you and what to do about
  it.
- [`vignette("inference-tests")`](https://jospablo777.github.io/best2/articles/inference-tests.html)
  shows how often the answers are right, with thousands of simulated
  experiments, and the caveats they revealed.
- [`vignette("large-samples")`](https://jospablo777.github.io/best2/articles/large-samples.html)
  goes up to 10 million rows per group, and shows how the intervals of
  the original `BEST` collapse when many rows are equal.
- [`vignette("recorded-behaviour")`](https://jospablo777.github.io/best2/articles/recorded-behaviour.html)
  has every result of every simulation, for each kind of data.
- [`vignette("skewed-outcomes")`](https://jospablo777.github.io/best2/articles/skewed-outcomes.html)
  covers skewed data, zeros and bounds.
- [`vignette("retention")`](https://jospablo777.github.io/best2/articles/retention.html)
  compares the time until users churn or buy, with censoring.
- [`vignette("priors")`](https://jospablo777.github.io/best2/articles/priors.html)
  says what the default prior believes and when to change it.
- [`vignette("automation")`](https://jospablo777.github.io/best2/articles/automation.html)
  runs tests from a scheduled job.
- [`vignette("migrating-from-best")`](https://jospablo777.github.io/best2/articles/migrating-from-best.html)
  maps `BEST` code to best2.
- [`vignette("model")`](https://jospablo777.github.io/best2/articles/model.html)
  writes out the model and its validation.
- `?best_fit`, `?best_decide` and `?autoplot.best2_fit` document every
  option; the site lists [all the
  functions](https://jospablo777.github.io/best2/reference/index.html).

## Authors

Little Mai supervises the project, she is a big fan of John Kruschke.

<img src="man/figures/little-mai.jpg" width="320" alt="Little Mai next to a copy of Doing Bayesian Data Analysis by John K. Kruschke, with four dogs on its cover">

## References

The model and the region of practical equivalence come from Kruschke
(2013); the `BEST` package by John K. Kruschke and Mike Meredith
implemented it first, and best2 shares no code with it. Every other
method in best2 comes from the works below, cited where it is used: each
help page lists the works behind its function, and `vignette("model")`
gives the validation of each part.

André, Q. (2022). Outlier exclusion procedures must be blind to the
researcher's hypothesis. *Journal of Experimental Psychology: General,
151*(1), 213-223. <https://doi.org/10.1037/xge0001069>

Angrist, J. D., Imbens, G. W., & Rubin, D. B. (1996). Identification of
causal effects using instrumental variables. *Journal of the American
Statistical Association, 91*(434), 444-455.
<https://doi.org/10.1080/01621459.1996.10476902>

Azevedo, E. M., Deng, A., Montiel Olea, J. L., & Weyl, E. G. (2019).
Empirical Bayes estimation of treatment effects with many A/B tests: An
overview. *AEA Papers and Proceedings, 109*, 43-47.
<https://doi.org/10.1257/pandp.20191003>

Benjamini, Y., & Hochberg, Y. (1995). Controlling the false discovery
rate: A practical and powerful approach to multiple testing. *Journal of
the Royal Statistical Society: Series B, 57*(1), 289-300.
<https://doi.org/10.1111/j.2517-6161.1995.tb02031.x>

Chechile, R. A. (2020). A Bayesian analysis for the Mann-Whitney
statistic. *Communications in Statistics - Theory and Methods, 49*(3),
670-696. <https://doi.org/10.1080/03610926.2018.1549247>

Bertrand, M., Duflo, E., & Mullainathan, S. (2004). How much should we
trust differences-in-differences estimates? *The Quarterly Journal of
Economics, 119*(1), 249-275.
<https://doi.org/10.1162/003355304772839588>

Cochran, W. G. (1954). The combination of estimates from different
experiments. *Biometrics, 10*(1), 101-129.
<https://doi.org/10.2307/3001666>

Deng, A., & Hu, V. (2015). Diluted treatment effect estimation for
trigger analysis in online controlled experiments. In *Proceedings of
the Eighth ACM International Conference on Web Search and Data Mining*
(pp. 349-358). https://doi.org/10.1145/2684822.2685307

Deng, A., Knoblich, U., & Lu, J. (2018). Applying the delta method in
metric analytics: A practical guide with novel ideas. In *Proceedings of
the 24th ACM SIGKDD International Conference on Knowledge Discovery &
Data Mining* (pp. 233-242). <https://doi.org/10.1145/3219819.3219919>

Deng, A., Xu, Y., Kohavi, R., & Walker, T. (2013). Improving the
sensitivity of online controlled experiments by utilizing pre-experiment
data. *WSDM '13*, 123-132. <https://doi.org/10.1145/2433396.2433413>

Dunson, D. B., & Neelon, B. (2003). Bayesian inference on
order-constrained parameters in generalized linear models. *Biometrics,
59*(2), 286-295. <https://doi.org/10.1111/1541-0420.00035>

Efron, B. (2016). Empirical Bayes deconvolution estimates. *Biometrika,
103*(1), 1-20. <https://doi.org/10.1093/biomet/asv068>

Fabijan, A., Gupchup, J., Gupta, S., Omhover, J., Qin, W., Vermeer, L.,
& Dmitriev, P. (2019). Diagnosing sample ratio mismatch in online
controlled experiments: A taxonomy and rules of thumb for practitioners.
In *Proceedings of the 25th ACM SIGKDD International Conference on
Knowledge Discovery & Data Mining* (pp. 2156-2164).
<https://doi.org/10.1145/3292500.3330722>

Feit, E. M., & Berman, R. (2019). Test & roll: Profit-maximizing A/B
tests. *Marketing Science, 38*(6), 1038-1058.
https://doi.org/10.1287/mksc.2019.1194

Gabry, J., Simpson, D., Vehtari, A., Betancourt, M., & Gelman, A.
(2019). Visualization in Bayesian workflow. *Journal of the Royal
Statistical Society: Series A, 182*(2), 389-402.
<https://doi.org/10.1111/rssa.12378>

Gelman, A., & Carlin, J. (2014). Beyond power calculations: Assessing
type S (sign) and type M (magnitude) errors. *Perspectives on
Psychological Science, 9*(6), 641-651.
<https://doi.org/10.1177/1745691614551642>

Gelman, A., Hill, J., & Yajima, M. (2012). Why we (usually) don't have
to worry about multiple comparisons. *Journal of Research on Educational
Effectiveness, 5*(2), 189-211.
https://doi.org/10.1080/19345747.2011.618213

Gronau, Q. F., Raj K. N., A., & Wagenmakers, E.-J. (2021). Informed
Bayesian inference for the A/B test. *Journal of Statistical Software,
100*(17), 1-39. <https://doi.org/10.18637/jss.v100.i17>

Higgins, J. P. T., & Thompson, S. G. (2002). Quantifying heterogeneity
in a meta-analysis. *Statistics in Medicine, 21*(11), 1539-1558.
<https://doi.org/10.1002/sim.1186>

Hjort, N. L. (1990). Nonparametric Bayes estimators based on beta
processes in models for life history data. *The Annals of Statistics,
18*(3), 1259-1294. <https://doi.org/10.1214/aos/1176347749>

Hohnhold, H., O'Brien, D., & Tang, D. (2015). Focusing on the long-term:
It's good for users and business. In *Proceedings of the 21th ACM SIGKDD
International Conference on Knowledge Discovery and Data Mining* (pp.
1849-1858). https://doi.org/10.1145/2783258.2788583

Jeng, M. (2023, August 2). *A/B interactions: A call to relax*.
Microsoft Research, Experimentation Platform.
<https://www.microsoft.com/en-us/research/articles/a-b-interactions-a-call-to-relax/>

Kallioinen, N., Paananen, T., Bürkner, P.-C., & Vehtari, A. (2024).
Detecting and diagnosing prior and likelihood sensitivity with
power-scaling. *Statistics and Computing, 34*, 57.
<https://doi.org/10.1007/s11222-023-10366-5>

Koenker, R., & Gu, J. (2026). *Empirical Bayes: Some tools, rules and
duals*. Cambridge University Press.

Kohavi, R., Deng, A., & Vermeer, L. (2022). A/B testing intuition
busters: Common misunderstandings in online controlled experiments. In
*Proceedings of the 28th ACM SIGKDD Conference on Knowledge Discovery
and Data Mining* (pp. 3168-3177).
<https://doi.org/10.1145/3534678.3539160>

Kruschke, J. K. (2013). Bayesian estimation supersedes the *t* test.
*Journal of Experimental Psychology: General, 142*(2), 573-603.
<https://doi.org/10.1037/a0029146>

Kruschke, J. K. (2018). Rejecting or accepting parameter values in
Bayesian estimation. *Advances in Methods and Practices in Psychological
Science, 1*(2), 270-280. <https://doi.org/10.1177/2515245918771304>

Kruschke, J. K. (2021). Bayesian analysis reporting guidelines. *Nature
Human Behaviour, 5*, 1282-1291.
<https://doi.org/10.1038/s41562-021-01177-7>

Laird, N. M., & Louis, T. A. (1987). Empirical Bayes confidence
intervals based on bootstrap samples. *Journal of the American
Statistical Association, 82*(399), 739-750.
https://doi.org/10.1080/01621459.1987.10478490

Lan, K. K. G., & DeMets, D. L. (1983). Discrete sequential boundaries
for clinical trials. *Biometrika, 70*(3), 659-663.
<https://doi.org/10.1093/biomet/70.3.659>

Lin, W. (2013). Agnostic notes on regression adjustments to experimental
data: Reexamining Freedman's critique. *The Annals of Applied
Statistics, 7*(1), 295-318. <https://doi.org/10.1214/12-AOAS583>

Mitchell, C., Drake, A., Litz, J., & Vaz, G. (2020, October 21).
p-Values for your p-values: Validating metric trustworthiness by
simulated A/A tests. *Microsoft Research blog, Experimentation
Platform*.
<https://www.microsoft.com/en-us/research/articles/p-values-for-your-p-values-validating-metric-trustworthiness-by-simulated-a-a-tests/>

Mueller, M. J. I. (2024). *Meta-experiments: Improving experimentation
through experimentation*. arXiv.
<https://doi.org/10.48550/arXiv.2406.16629>

Müller, U. K. (2013). Risk of Bayesian inference in misspecified models,
and the sandwich covariance matrix. *Econometrica, 81*(5), 1805-1849.
<https://doi.org/10.3982/ECTA9097>

Raiffa, H., & Schlaifer, R. (1961). *Applied statistical decision
theory*. Harvard University.

Romano, Y., Patterson, E., & Candès, E. (2019). Conformalized quantile
regression. *Advances in Neural Information Processing Systems, 32*.

Rousselet, G. A., Pernet, C. R., & Wilcox, R. R. (2017). Beyond
differences in means: Robust graphical methods to compare two groups in
neuroscience. *European Journal of Neuroscience, 46*(2), 1738-1748.
<https://doi.org/10.1111/ejn.13610>

Royston, P., & Parmar, M. K. B. (2013). Restricted mean survival time:
An alternative to the hazard ratio for the design and analysis of
randomized trials with a time-to-event outcome. *BMC Medical Research
Methodology, 13*, 152. <https://doi.org/10.1186/1471-2288-13-152>

Sadeghi, S., Gupta, S., Gramatovici, S., Lu, J., Ai, H., & Zhang, R.
(2022). Novelty and primacy: A long-term estimator for online
experiments. *Technometrics, 64*(4), 524-534.
https://doi.org/10.1080/00401706.2022.2124309

Säilynoja, T., Johnson, A. R., Martin, O. A., & Vehtari, A. (2025).
Recommendations for visual predictive checks in Bayesian workflow.
*Journal of Visualization and Interaction*.
<https://doi.org/10.54337/jovi.v1i1.11478>

Saveski, M., Pouget-Abadie, J., Saint-Jacques, G., Duan, W., Ghosh, S.,
Xu, Y., & Airoldi, E. M. (2017). Detecting network effects: Randomizing
over randomized experiments. In *Proceedings of the 23rd ACM SIGKDD
International Conference on Knowledge Discovery and Data Mining* (pp.
1027-1035). <https://doi.org/10.1145/3097983.3098192>

Schuirmann, D. J. (1987). A comparison of the two one-sided tests
procedure and the power approach for assessing the equivalence of
average bioavailability. *Journal of Pharmacokinetics and
Biopharmaceutics, 15*(6), 657-680. <https://doi.org/10.1007/BF01068419>

Schultzberg, M., & Frånberg, M. (2026). Bayesian inference procedures
for A/B testing: An overview. *arXiv*.
<https://doi.org/10.48550/arXiv.2608.12949>

Schultzberg, M., Ankargren, S., & Frånberg, M. (2024). Risk-aware
product decisions in A/B tests with multiple metrics. *arXiv*.
<https://doi.org/10.48550/arXiv.2402.11609>

Sherman, J., & Singh, J. (2021, November 4). Simulated bootstrapped A/A
tests. *Twitch blog*.
<https://blog.twitch.tv/en/2021/11/04/simulated-bootstrapped-aa-tests-1/>

Simpson, D., Rue, H., Riebler, A., Martins, T. G., & Sørbye, S. H.
(2017). Penalising model component complexity: A principled, practical
approach to constructing priors. *Statistical Science, 32*(1), 1-28.
<https://doi.org/10.1214/16-STS576>

Smyth, G. K. (2004). Linear models and empirical Bayes methods for
assessing differential expression in microarray experiments.
*Statistical Applications in Genetics and Molecular Biology, 3*(1),
1-25. <https://doi.org/10.2202/1544-6115.1027>

Vehtari, A., Gelman, A., & Gabry, J. (2017). Practical Bayesian model
evaluation using leave-one-out cross-validation and WAIC. *Statistics
and Computing, 27*(5), 1413-1432.
<https://doi.org/10.1007/s11222-016-9696-4>

Vehtari, A., Gelman, A., Simpson, D., Carpenter, B., & Bürkner, P.-C.
(2021). Rank-normalization, folding, and localization: An improved R-hat
for assessing convergence of MCMC (with discussion). *Bayesian Analysis,
16*(2), 667-718. <https://doi.org/10.1214/20-BA1221>

Ville, J. (1939). *Étude critique de la notion de collectif*.
Gauthier-Villars.

Wacholder, S., Chanock, S., Garcia-Closas, M., El Ghormli, L., &
Rothman, N. (2004). Assessing the probability that a positive report is
false: An approach for molecular epidemiology studies. *Journal of the
National Cancer Institute, 96*(6), 434-442.
<https://doi.org/10.1093/jnci/djh075>

Welch, B. L. (1947). The generalization of "Student's" problem when
several different population variances are involved. *Biometrika,
34*(1-2), 28-35. <https://doi.org/10.1093/biomet/34.1-2.28>

Yuen, K. K. (1974). The two-sample trimmed t for unequal population
variances. *Biometrika, 61*(1), 165-170.
<https://doi.org/10.1093/biomet/61.1.165>

Zaidi, A., Friedberg, R., Khan, S., Leow, Y.-Y., Soneji, M., Nassif, H.,
& Mudd, R. (2025). Bayesian predictive probabilities for online
experimentation. *arXiv*. <https://doi.org/10.48550/arXiv.2511.06320>
