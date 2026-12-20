
# ============================================================
# FUSIONSRUNDE 10 (2026-12-20): Havnens Vin-kandidatrunde
# 31 klynger / 44 tabere. 3.580 -> 3.535 produkter (incl. No. 57-tilskud), links uændret 4.520.
# Kilde: trgm-sweep Havnens-links vs. resten (sim > 0,35 + volumen-slækning + ABV +-0,5),
# 220 kandidatrækker gennemgået manuelt; tvivlscases PDP-verificeret (Spitus cookie-mur = uverificerbare).
# Script: fusion_round10_havnens.sql (JSON-klynger, slug-vagt, keeper: volumen>abv>billede>aeldste).
# AFGØRELSER (Jonas): Monsters Jamaica/Colombia = Anansi/Caimán (fuseret begge);
# Puntacana Tesoro = Glud Tesoro XO (fuseret); Santiago 20 år gaveæske = ren emballage (fuseret);
# Barlife Ron Quorhum Encanto FL 70 = PDP-tjek-køen (IKKE fuseret).
# AFVIST: alle A.H. Riise <-> Old St. Croix-kryds (forskellige brands), CDI <-> Navy Island,
# Rum Nation Guatemala XO <-> Planteray 20th (20-butiks-kryds = støj), SBS lande-kryds,
# English Harbour Port/Sherry + Don Q Vermouth + Navy Island Port/Sauternes (andre fadfinish),
# Stroh 80 50cl/20cl/0,5L + Jägertee 50cl (formater), Quorhum ANTILIA/Cask Strength/Oporto,
# NPU Old Edition + Signature/Batch 1 + Puntacana XOX (Spitus, uverificerbare).
# NB: A.H. Riise NPU Very Rare og Signatur MBC var ALLEREDE flettet (flere links samme slug).
# NB: A.H. Riise Signatur MBC: Supervin-PDP = 'Hver Version < 2.000 flasker, nummereret'
# -> Spitus Signature/Batch 1 kan være andre batches; holdes separate indtil verificeret.
# Redirects: 44 par fanget i romkat_redirects_20261220 + No. 57-tilskud;
# 45 sources indsat i next.config.ts (403 total). Kollisionstjek mod eksisterende: 0 fund.
# ============================================================

# Runde 10-redirects (taber|keeper):
espero-caribbean-banana-rum-liquer|a-michler-ron-espero-caribbean-banana-rum
ron-espero-caribbean-banana-rum|a-michler-ron-espero-caribbean-banana-rum
espero-caribbean-coconut-rum-40-procent-gaveaeske-med-to-glas|a-michler-ron-espero-coconut-rum-gavesaet-med-2-glas-romlikor
espero-caribbean-coconut|a-michler-ron-espero-coconut-rum-romlikor
ron-espero-coconut-rum|a-michler-ron-espero-coconut-rum-romlikor
autentico-nativo-overproof-panama|autentico-nativo-overproof-rum
autentico-nativo-15-y-o-romflaske-fra-panama-med-15-ars-lagring-autentico-nativo-15-y-o-modnet-panamansk-rom-med-vanilje-og-torret-frugt-autentico-nativo-15-ar-gammel-rom-panama-mork-flaske-med-elegant-label|autentico-nativo-rum-15-ars
autentico-nativo-rum-xo|autentico-nativo-xo-panama-elegant-mork-romflaske-panama-rom-autentico-nativo-xo-lagret-i-cognacfadsfade-autentico-nativo-xo-premium-panamansk-rom-med-gylden-ravfarve
don-q-151-overproof-rom|don-q-151-overproof-puerto-rico-rom
don-q-151-proof|don-q-151-overproof-puerto-rico-rom
don-q-double-wood-port-cask-finish|don-q-double-cask-port-finish-rom
english-harbour-5-y-o-madeira-cask-finish|english-harbour-madeira-cask-finish-rom
oliver-s-exquisito-1990|exquisito-1990-oliver-ron-de-santo-domingo-dominikanske-republik-rom
oliver-s-exquisito-soleras-1990-rom|exquisito-1990-oliver-ron-de-santo-domingo-dominikanske-republik-rom
alt-tekst-alternativ-tekst-monsters-of-rum-jamaica-mork-og-intens-jamaicansk-romflaske-jamaica-rum-monsters-of-rum-kraftfuld-stil-fra-caribien-monsters-of-rum-jamaica-hojester-rom-med-tropisk-frugtkarakter|monsters-of-rum-anansi-jamaicansk-rom
monsters-of-rum-colombia|monsters-of-rum-caiman-colombiansk-rom
navy-island-jamaica-navy-str|navy-island-navy-strength-jamaica
navy-island-navy-strength-rom|navy-island-navy-strength-jamaica
old-st-croix-elixir-orange-grove-2|old-st-croix-elixir-orange-grove
old-st-croix-elixir-orange-grove-fl-70-2|old-st-croix-elixir-orange-grove
old-st-croix-royal-danish-navy-strength-sukkerrorsbaseret-spiritus|old-st-croix-royal-danish-navy-strength
opthimus-master-selection-12|opthimus-12-master-selection-rom
opthimus-rum-12-master-selection|opthimus-12-master-selection-rom
opthimus-21-magna-cum-laude-rom|opthimus-magna-cum-laude-21
opthimus-25-summa-cum-laude-rom|opthimus-summa-cum-laude-25
oliver-oliver-puntacana-tesoro-xo|puntacana-tesoro
quorhum-encanto-13-artisanal-rum-2|quorhum-encanto-13-yo-artisanal-rum-flaske-med-rom
ron-quorhum-encanto|quorhum-encanto-13-yo-artisanal-rum-flaske-med-rom
quorhum-port-cask-limited-edition-rum|quorhum-port-cask-limited-edition-rom
quorhum-terra-nova-16-artisanal-rum-2|quorhum-terra-nova-16-years-artisanal-rum-flaske-med-rom
ron-sostenible-8-ar-triple-cask-rom|ron-sostenible-8-ar-triple-cask-the-conscious-choice-dominikanske-republik-rom
ron-sostenible-triple-cask-8-y-o|ron-sostenible-8-ar-triple-cask-the-conscious-choice-dominikanske-republik-rom
venezuela-xo-25th-anniversary-rum-nation|rum-nation-venezuela-xo-25th-anniversary
eksklusiv-flaske-af-ron-santiago-de-cuba-20-years-old-extra-anejo-rom-i-elegant-gaveaeske|santiago-de-cuba-20-ars-rom
ron-santiago-de-cuba-20-ars-extra-anejo-gran-reserva-cuba|santiago-de-cuba-20-ars-rom
ron-santiago-de-cuba-20-y-o-extra-anejo|santiago-de-cuba-20-ars-rom
ostrigsk-inlander-rum-med-karamel-krydderier-og-toastet-sukker-perfekt-til-cocktails-og-varme-drikke|stroh-80-2
stroh-jagertee-2|stroh-jagertee
stroh-80-original-inlander-rum-1-liters-flaske-med-den-ikoniske-buede-form-og-orange-etiket-fra-havnens-vin|stroh-original
takamaka-blanc-rum|takamaka-blanc-seychellerne-hvid-rom
takamaka-rum-blanc-lys-romflaske-med-eksotisk-etiket-fra-seychellerne-hos-havnens-vin|takamaka-blanc-seychellerne-hvid-rom
terra-verde-cask-strength-x-o|terra-verde-xo-cask-strength
worthy-park-rom-calvados-finish-limited-edt|worthy-park-special-cask-finish-calvados-10-y-o-mork-jamaicansk-romflaske-worthy-park-calvados-finish-10-ar-pot-still-rom-med-aeble-og-traenoter-worthy-park-jamaica-calvados-finish-limited-edition-10-ar-gammel-romflaske
worthy-park-special-cask-series-calvados-rom|worthy-park-special-cask-finish-calvados-10-y-o-mork-jamaicansk-romflaske-worthy-park-calvados-finish-10-ar-pot-still-rom-med-aeble-og-traenoter-worthy-park-jamaica-calvados-finish-limited-edition-10-ar-gammel-romflaske
