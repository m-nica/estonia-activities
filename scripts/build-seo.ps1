<#
.SYNOPSIS
  Pre-renders all activity cards + rich JSON-LD into index.html,
  generates 13 dedicated static SEO landing pages, and updates sitemap.xml.
  Run this script anytime baseTours in index.html is updated.
#>
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$indexPath = Join-Path $repoRoot 'index.html'
$sitemapPath = Join-Path $repoRoot 'sitemap.xml'
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)
$today = (Get-Date).ToString('yyyy-MM-dd')

function HtmlEsc([string]$s) {
  if ([string]::IsNullOrEmpty($s)) { return '' }
  return [System.Net.WebUtility]::HtmlEncode($s)
}

$html = [System.IO.File]::ReadAllText($indexPath, [System.Text.Encoding]::UTF8)

# 1. Extract baseTours JSON array from index.html
$toursMatch = [regex]::Match($html, 'const baseTours = (\[.*?\]);\s*\r?\n\s*const activeTours', 'Singleline')
if (-not $toursMatch.Success) {
  throw 'Could not locate baseTours array in index.html'
}
$tours = $toursMatch.Groups[1].Value | ConvertFrom-Json
Write-Host "Parsed $($tours.Count) activities from index.html"

# 2. Mirror activityPhotos & photoForActivity from index.html
$activityPhotos = @{
  bike = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/d/d3/Forests_around_Soodla_River.jpg/960px-Forests_around_Soodla_River.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Forests_around_Soodla_River.jpg'
    credit = 'Pine forests and trails around Soodla River, Kõrvemaa · Hannu · Public domain'
    exactLocation = $true
  }
  sup = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/6/64/Stand-up_paddleboarding_on_Lake_Michigan_%289722656744%29.jpg/960px-Stand-up_paddleboarding_on_Lake_Michigan_%289722656744%29.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Stand-up_paddleboarding_on_Lake_Michigan_(9722656744).jpg'
    credit = 'Illustrative photo · Ben Schumin · CC BY-SA 2.0'
  }
  canoe = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/76/Kanu-Hafen_Karuskose_an_der_Raudna_im_Soomaa-Nationalpark_in_Estland_-_panoramio.jpg/960px-Kanu-Hafen_Karuskose_an_der_Raudna_im_Soomaa-Nationalpark_in_Estland_-_panoramio.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Kanu-Hafen_Karuskose_an_der_Raudna_im_Soomaa-Nationalpark_in_Estland_-_panoramio.jpg'
    credit = 'Karuskose canoe haven, Soomaa National Park · Panoramio · CC BY 3.0'
    exactLocation = $true
  }
  bog = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/f/f6/Viru_Bog%2C_Parque_Nacional_Lahemaa%2C_Estonia%2C_2012-08-12%2C_DD_07.JPG/960px-Viru_Bog%2C_Parque_Nacional_Lahemaa%2C_Estonia%2C_2012-08-12%2C_DD_07.JPG'
    page = 'https://commons.wikimedia.org/wiki/File:Viru_Bog,_Parque_Nacional_Lahemaa,_Estonia,_2012-08-12,_DD_07.JPG'
    credit = 'Illustrative photo · Diego Delso · CC BY-SA 3.0'
  }
  bear = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/9/94/Eurasian_brown_bear_%28Ursus_arctos_arctos%29_female_1.jpg/960px-Eurasian_brown_bear_%28Ursus_arctos_arctos%29_female_1.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Eurasian_brown_bear_(Ursus_arctos_arctos)_female_1.jpg'
    credit = 'Illustrative photo · Charles J. Sharp · CC BY-SA 4.0'
  }
  lynx = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/d/d8/Lynx_lynx-4.JPG/960px-Lynx_lynx-4.JPG'
    page = 'https://commons.wikimedia.org/wiki/File:Lynx_lynx-4.JPG'
    credit = 'Illustrative photo · David Castor · Public domain'
  }
  squirrel = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/2/25/Pteromys_volans_0zz.jpg/960px-Pteromys_volans_0zz.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Pteromys_volans_0zz.jpg'
    credit = 'Illustrative photo · David J. Stang · CC BY-SA 4.0'
  }
  eider = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/9/95/Polysticta_stelleri%2C_Kiberg%2C_Vard%C3%B8%2C_Norway_92934764.jpg/960px-Polysticta_stelleri%2C_Kiberg%2C_Vard%C3%B8%2C_Norway_92934764.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Polysticta_stelleri,_Kiberg,_Vard%C3%B8,_Norway_92934764.jpg'
    credit = 'Illustrative photo · Christoph Moning · CC BY 4.0'
  }
  eagle = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/0/09/001_Wild_Golden_Eagle_and_Majinghorn_Pfyn-Finges_Photo_by_Giles_Laurent.jpg/960px-001_Wild_Golden_Eagle_and_Majinghorn_Pfyn-Finges_Photo_by_Giles_Laurent.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:001_Wild_Golden_Eagle_and_Majinghorn_Pfyn-Finges_Photo_by_Giles_Laurent.jpg'
    credit = 'Illustrative photo · Giles Laurent · CC BY-SA 4.0'
  }
  bird = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/8/8a/Flock_of_birds_in_flight_in_Estonia_2010.jpg/960px-Flock_of_birds_in_flight_in_Estonia_2010.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Flock_of_birds_in_flight_in_Estonia_2010.jpg'
    credit = 'Illustrative photo · Oleg Yu. Novikov · CC BY 3.0'
  }
  seal = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/6/63/021_Wild_smiling_harbor_seal_at_J%C3%B6kuls%C3%A1rl%C3%B3n_%28Iceland%29_Photo_by_Giles_Laurent.jpg/960px-021_Wild_smiling_harbor_seal_at_J%C3%B6kuls%C3%A1rl%C3%B3n_%28Iceland%29_Photo_by_Giles_Laurent.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:021_Wild_smiling_harbor_seal_at_J%C3%B6kuls%C3%A1rl%C3%B3n_(Iceland)_Photo_by_Giles_Laurent.jpg'
    credit = 'Illustrative photo · Giles Laurent · CC BY-SA 4.0'
  }
  husky = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/0/0d/Sled_dog_on_Svalbard_eager_to_go_on_a_hike.jpg/960px-Sled_dog_on_Svalbard_eager_to_go_on_a_hike.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Sled_dog_on_Svalbard_eager_to_go_on_a_hike.jpg'
    credit = 'Illustrative photo · AWeith · CC BY-SA 4.0'
  }
  snow = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/0/0a/Haanja_suusamaratoni_rada_Hot%C3%B5m%C3%A4el.jpg/960px-Haanja_suusamaratoni_rada_Hot%C3%B5m%C3%A4el.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Haanja_suusamaratoni_rada_Hot%C3%B5m%C3%A4el.jpg'
    credit = 'Winter skiing track in Haanja, Southern Estonia · Minnekon · CC BY-SA 4.0'
    exactLocation = $true
  }
  tallinn = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/b/bc/Old_Town_of_Tallinn%2C_Tallinn%2C_Estonia_-_panoramio_%2839%29.jpg/960px-Old_Town_of_Tallinn%2C_Tallinn%2C_Estonia_-_panoramio_%2839%29.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Old_Town_of_Tallinn,_Tallinn,_Estonia_-_panoramio_(39).jpg'
    credit = 'Illustrative photo · Ben Bender · CC BY-SA 3.0'
  }
  adventurePark = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/7f/Adventure_Park_in_Tambov_-_01.jpg/960px-Adventure_Park_in_Tambov_-_01.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Adventure_Park_in_Tambov_-_01.jpg'
    credit = 'Illustrative photo · Alexander Novikov · CC BY-SA 4.0'
  }
  kuressaareCastle = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/c/ca/Kuressaare-linnus%2C_2010.jpg/960px-Kuressaare-linnus%2C_2010.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Kuressaare-linnus,_2010.jpg'
    credit = 'Kuressaare Castle · WikedKentaur · CC BY-SA 3.0'
    exactLocation = $true
  }
  aavikHouse = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/1/15/Aavikute_majamuuseum.jpg/960px-Aavikute_majamuuseum.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Aavikute_majamuuseum.jpg'
    credit = "Aavik’s House Museum · Ave Maria Mõistlik · CC BY-SA 2.5"
    exactLocation = $true
  }
  mihkliFarm = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/6/65/Mihkli_Talumuuseum_2009_-_003.JPG/960px-Mihkli_Talumuuseum_2009_-_003.JPG'
    page = 'https://commons.wikimedia.org/wiki/File:Mihkli_Talumuuseum_2009_-_003.JPG'
    credit = 'Mihkli Farm Museum · Ivo Kruusamägi · CC BY 3.0'
    exactLocation = $true
  }
  paasikuParty = @{
    img = 'https://paasiku.ee/wp-content/uploads/2023/07/IMG_4933-1024x768.jpg'
    page = 'https://paasiku.ee/en/glamping-party-package/'
    credit = 'Photo from Paasiku Dogs Manor'
    alt = 'Decorated glamping tent for a party at Paasiku Dogs Manor'
  }
  paasikuRomantic = @{
    img = 'https://paasiku.ee/wp-content/uploads/2023/08/image1-11-scaled-e1692078934243-1024x726.jpeg'
    page = 'https://paasiku.ee/en/romantic-glamping/'
    credit = 'Photo from Paasiku Dogs Manor'
    alt = 'Picnic in a decorated glamping tent at Paasiku Dogs Manor'
  }
  oanduForest = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/5/50/Oandu_loodusmets.jpg/960px-Oandu_loodusmets.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Oandu_loodusmets.jpg'
    credit = 'Oandu old-growth forest · Margus6 · CC BY-SA 4.0'
    alt = 'Oandu old-growth forest in Lahemaa National Park'
  }
  rougeCanyon = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/9/95/Hinni_kanjon.jpg/960px-Hinni_kanjon.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Hinni_kanjon.jpg'
    credit = 'Hinni Canyon · Vaido Otsar · CC BY 3.0'
    alt = 'Hinni Canyon on the Rõuge Primeval Valley Hiking Trail'
  }
  estfishRental = @{
    img = 'https://www.estfish.ee/photos/Varustus%20-%20Kalast%20kahe%20tipuga%20-%202020%20-%20foto%20Robert%20Lang-0713_large.jpg'
    page = 'https://www.estfish.ee/en/e-shop/products/fishing-equipment-rental'
    credit = 'Photo from EstFish (Robert Lang)'
    alt = 'Spinning rod and reel fishing equipment by EstFish on the Estonian coast'
  }
  estfishIce = @{
    img = 'https://www.estfish.ee/photos/IMG_5497.jpg'
    page = 'https://www.estfish.ee/en/e-shop/products/jaapuuk'
    credit = 'Photo from EstFish'
    alt = 'Winter perch catch and ice fishing gear on an EstFish ice fishing trip'
  }
  estfishSeaTrout = @{
    img = 'https://www.estfish.ee/photos/73E82A3C-64EE-443D-ABDB-3F328F65F0F6_large.JPEG'
    page = 'https://www.estfish.ee/en/e-shop/products/sea-trout-fishing-with-fish'
    credit = 'Photo from EstFish'
    alt = 'Sea trout caught on the rocky Estonian coast with EstFish'
  }
  estfishSeaTroutTwo = @{
    img = 'https://www.estfish.ee/photos/p%C3%BC%C3%BCgipildid%20-%20p%C3%A4rispea%20-%20kalast%20kahe%20tipuga%20-%202020%20-%20foto%20robert%20lang-1183_huge.JPG'
    page = 'https://www.estfish.ee/en/e-shop/products/guided-sea-trout-sishing-trip-for-two-puuk-kahele-koos-kalastusgiidiga'
    credit = 'Photo from EstFish (Robert Lang)'
    alt = "Two anglers wading and casting for sea trout on Estonia's northern coast with EstFish"
  }
  estfishSeal = @{
    img = 'https://www.estfish.ee/photos/IMG_4742.JPG'
    page = 'https://www.estfish.ee/en/e-shop/products/hulgevaatlusretk'
    credit = 'Photo from EstFish'
    alt = 'Baltic grey seal resting on a coastal rock near the Malusi Islands on an EstFish trip'
  }
  estfishBoat = @{
    img = 'https://www.estfish.ee/photos/3941b7fd-bf8d-494d-9af0-c171d01f8856-1_large.webp'
    page = 'https://www.estfish.ee/en/e-shop/products/boat-fishing-trips-sea-trout-pike-ja-garfish'
    credit = 'Photo from EstFish'
    alt = 'EstFish motorboat fishing trip in clear Estonian coastal waters'
  }
  kraadiKeilaCanoe = @{
    img = '/images/360kraadi/keila-canoe.jpg'
    page = 'https://360.ee/en/matkad/kayak-tours/canoeing-on-the-keila-river/'
    credit = 'Photo from 360 KRAADI'
    alt = 'Group paddling green 360 KRAADI canoes down a sunlit Estonian river'
  }
  kraadiSeaKayak = @{
    img = '/images/360kraadi/sea-kayak.jpg'
    page = 'https://360.ee/en/matkad/kayak-tours/'
    credit = 'Photo from 360 KRAADI'
    alt = 'Paddler in a red 360 KRAADI sea kayak with spray skirt on coastal waters'
  }
  kraadiSoomaaCanoe = @{
    img = '/images/360kraadi/soomaa-canoe.jpg'
    page = 'https://360.ee/en/matkad/kayak-tours/fifth-season-in-soomaa/'
    credit = 'Photo from 360 KRAADI'
    alt = 'Canoeing in a 360 KRAADI canoe during high spring water'
  }
  kraadiSeliBogshoe = @{
    img = '/images/360kraadi/seli-bogshoe.jpg'
    page = 'https://360.ee/en/matkad/nature-walk-and-bogshoeing/canoe-trip-along-the-river-to-a-bogshoe-hike-in-the-bog/'
    credit = 'Photo from 360 KRAADI'
    alt = 'Group wearing bogshoes on a guided 360 KRAADI bog hike'
  }
  kraadiKorvemaaSnowshoe = @{
    img = '/images/360kraadi/korvemaa-snowshoe.webp'
    page = 'https://360.ee/en/matkad/kayak-tours/combined-canoe-and-snowshoe-trip-in-pohja-korvemaa-nature-reserve/'
    credit = 'Photo from 360 KRAADI'
    alt = 'Cold-season bogshoe and snowshoe hikers traversing a bog with 360 KRAADI'
  }
  natureToursCanoe = @{
    img = '/images/naturetours/canoe.jpg'
    page = 'https://naturetoursestonia.com/canoe-tours-in-emajoe-suursoo/'
    credit = 'Photo from Nature Tours Estonia'
    alt = 'Aerial view of canoes paddling winding delta channels in Emajõe-Suursoo with Nature Tours Estonia'
  }
  natureToursForaging = @{
    img = '/images/naturetours/foraging.jpg'
    page = 'https://naturetoursestonia.com/foraging-tours/'
    credit = 'Photo from Nature Tours Estonia'
    alt = 'Wicker basket filled with freshly foraged wild mushrooms in an Estonian forest with Nature Tours Estonia'
  }
  haapsaluCastle = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/6/64/Haapsalu_Castle.jpg/960px-Haapsalu_Castle.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Haapsalu_Castle.jpg'
    credit = 'Haapsalu Episcopal Castle · Sander Säde · CC BY 3.0'
    exactLocation = $true
  }
  haapsaluStation = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/9/90/Haapsalu_raudteejaam.jpg/960px-Haapsalu_raudteejaam.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Haapsalu_raudteejaam.jpg'
    credit = 'Haapsalu Railway Station · Anvelt · CC BY-SA 3.0 EE'
    exactLocation = $true
  }
  openAirMuseum = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/e/e6/Eesti_Vaba%C3%B5humuuseum.jpg/960px-Eesti_Vaba%C3%B5humuuseum.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Eesti_Vaba%C3%B5humuuseum.jpg'
    credit = 'Estonian Open Air Museum · Liilia Moroz · CC0'
    exactLocation = $true
  }
  miningMuseum = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/3/3b/Kohtla_kaevandus_94_%2803%29.jpg/960px-Kohtla_kaevandus_94_%2803%29.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Kohtla_kaevandus_94_(03).jpg'
    credit = 'Kohtla Mine, Ida-Virumaa · Jaan Künnap · CC BY-SA 4.0'
    exactLocation = $true
  }
  estonianHorse = @{
    img = 'https://upload.wikimedia.org/wikipedia/commons/1/17/Estonian_native_horse.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Estonian_native_horse.jpg'
    credit = 'Estonian Native Horse · Rozpravka · CC BY-SA 3.0'
    alt = 'Estonian native horse grazing in coastal pasture'
  }
  fishing = @{
    img = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/0/06/Flyfishing.jpg/960px-Flyfishing.jpg'
    page = 'https://commons.wikimedia.org/wiki/File:Flyfishing.jpg'
    credit = 'Illustrative photo · Ziga · Public domain'
    alt = 'Angler fishing along a clear northern river'
  }
}

function Get-PhotoForActivity($item) {
  $t = $item.title.ToLowerInvariant()
  if ($item.provider -eq 'Nature Tours Estonia') {
    if ($t.Contains('mushroom') -or $t.Contains('berry')) { return $activityPhotos.natureToursForaging }
    return $activityPhotos.natureToursCanoe
  }
  if ($item.provider -eq '360 KRAADI') {
    if ($t.Contains('keila')) { return $activityPhotos.kraadiKeilaCanoe }
    if ($t.Contains('sea kayak')) { return $activityPhotos.kraadiSeaKayak }
    if ($t.Contains('fifth-season') -or $t.Contains('soomaa')) { return $activityPhotos.kraadiSoomaaCanoe }
    if ($t.Contains('seli bog')) { return $activityPhotos.kraadiSeliBogshoe }
    if ($t.Contains('kõrvemaa')) { return $activityPhotos.kraadiKorvemaaSnowshoe }
  }
  if ($item.provider -eq 'EstFish') {
    if ($t.Contains('equipment rental')) { return $activityPhotos.estfishRental }
    if ($t.Contains('ice fishing')) { return $activityPhotos.estfishIce }
    if ($t.Contains('sea trout') -and $t.Contains('for two')) { return $activityPhotos.estfishSeaTroutTwo }
    if ($t.Contains('sea trout')) { return $activityPhotos.estfishSeaTrout }
    if ($t.Contains('seal watching')) { return $activityPhotos.estfishSeal }
    if ($t.Contains('boat fishing')) { return $activityPhotos.estfishBoat }
  }
  if ($t.Contains('haapsalu episcopal castle')) { return $activityPhotos.haapsaluCastle }
  if ($t.Contains('railway museum') -or $t.Contains('little peter')) { return $activityPhotos.haapsaluStation }
  if ($t.Contains('open air museum')) { return $activityPhotos.openAirMuseum }
  if ($t.Contains('underground mine') -or $t.Contains('mining landscape')) { return $activityPhotos.miningMuseum }
  if ($t.Contains('horseback') -or $t.Contains('horse carriage')) { return $activityPhotos.estonianHorse }
  if ($t.Contains('karakatitsa') -or $t.Contains('ice fishing')) { return $activityPhotos.snow }
  if ($t.Contains('fishing') -or $t.Contains('angling') -or $t.Contains('crayfish')) { return $activityPhotos.fishing }
  if ($t.Contains('wildlife watching tour')) { return $activityPhotos.oanduForest }
  if ($t.Contains('kuressaare castle')) { return $activityPhotos.kuressaareCastle }
  if ($t.Contains('aavik')) { return $activityPhotos.aavikHouse }
  if ($t.Contains('mihkli')) { return $activityPhotos.mihkliFarm }
  if ($t.Contains('adventure park') -or $t.Contains('treetop') -or $t.Contains('zipline') -or $t.Contains('climbing')) { return $activityPhotos.adventurePark }
  if ($t.Contains('rõuge')) { return $activityPhotos.rougeCanyon }
  if ($t.Contains('old-growth') -or $t.Contains('nature exploration')) { return $activityPhotos.oanduForest }
  if ($t.Contains('party in a glamping tent')) { return $activityPhotos.paasikuParty }
  if ($t.Contains('romantic glamping picnic for two')) { return $activityPhotos.paasikuRomantic }
  if ($t.Contains('flying squirrel') -or $t.Contains('squirrel')) { return $activityPhotos.squirrel }
  if ($t.Contains('eider')) { return $activityPhotos.eider }
  if ($t.Contains('eagle')) { return $activityPhotos.eagle }
  if ($t.Contains('bear')) { return $activityPhotos.bear }
  if ($t.Contains('lynx')) { return $activityPhotos.lynx }
  if ($t.Contains('wolf')) { return $activityPhotos.snow }
  if ($t.Contains('seal')) { return $activityPhotos.seal }
  if ($t.Contains('bird')) { return $activityPhotos.bird }
  if ($t.Contains('husky') -or $t.Contains('dog') -or $t.Contains('sledding') -or $t.Contains("children’s activity")) { return $activityPhotos.husky }
  if ($t.Contains('sup')) { return $activityPhotos.sup }
  if ($t.Contains('canoe') -or $t.Contains('boat trip') -or $t.Contains('boat tour') -or $t.Contains('boat cruise') -or $t.Contains('river cruise') -or $t.Contains('sail') -or $t.Contains('yacht') -or $t.Contains('surf') -or $t.Contains('barge') -or $t.Contains('raft') -or $t.Contains('kayak') -or $t.Contains('quarry')) { return $activityPhotos.canoe }
  if ($t.Contains('tallinn history') -or $t.Contains('old smithy')) { return $activityPhotos.tallinn }
  if ($t.Contains('ski') -or $t.Contains('snowshoe') -or $t.Contains('snowmobile') -or $t.Contains('kickspark') -or $t.Contains('kicksled') -or $t.Contains('kick-sled') -or $t.Contains('ice skating')) { return $activityPhotos.snow }
  if ($t.Contains('bike') -or $t.Contains('cycling') -or $t.Contains('uaz')) { return $activityPhotos.bike }
  return $activityPhotos.bog
}

function Render-CardHtml($item, [int]$index) {
  $photo = Get-PhotoForActivity $item
  $isFree = $item.costGroup -eq 'Free'
  $isPaid = $item.costGroup -eq 'Paid'
  $typeLabel = if ($isFree) { 'Free / public access' } elseif ($isPaid) { 'Paid' } else { 'See website' }
  $typeClass = if ($isFree) { 'badge-free' } elseif ($isPaid) { 'badge-paid' } else { 'badge-category' }

  $alt = if ($photo.alt) { $photo.alt } elseif ($photo.exactLocation) { ($photo.credit -split ' · ')[0] } else { "Illustrative photo for $($item.title)" }

  $specsParts = [System.Collections.Generic.List[string]]::new()
  if ($item.duration) {
    $specsParts.Add("<div class=""spec-item""><span class=""spec-label"">Duration</span><span class=""spec-val"" title=""$(HtmlEsc $item.duration)"">$(HtmlEsc $item.duration)</span></div>")
  }
  if ($item.style) {
    $specsParts.Add("<div class=""spec-item""><span class=""spec-label"">Style</span><span class=""spec-val"" title=""$(HtmlEsc $item.style)"">$(HtmlEsc $item.style)</span></div>")
  }
  if ($item.minGroup) {
    $specsParts.Add("<div class=""spec-item""><span class=""spec-label"">Min. Group</span><span class=""spec-val"" title=""$(HtmlEsc $item.minGroup)"">$(HtmlEsc $item.minGroup)</span></div>")
  }
  if ($item.languages) {
    $specsParts.Add("<div class=""spec-item""><span class=""spec-label"">Languages</span><span class=""spec-val"" title=""$(HtmlEsc $item.languages)"">$(HtmlEsc $item.languages)</span></div>")
  }
  if ($item.level) {
    $specsParts.Add("<div class=""spec-item""><span class=""spec-label"">Level</span><span class=""spec-val"" title=""$(HtmlEsc $item.level)"">$(HtmlEsc $item.level)</span></div>")
  }
  if ($item.meeting) {
    $specsParts.Add("<div class=""spec-item""><span class=""spec-label"">Meeting / Access</span><span class=""spec-val"" title=""$(HtmlEsc $item.meeting)"">$(HtmlEsc $item.meeting)</span></div>")
  }
  $specsHtml = if ($specsParts.Count -gt 0) { "<div class=""specs-grid"">$($specsParts -join '')</div>" } else { '' }
  $seasonHtml = if ($item.season) { "<span class=""badge badge-season"">🗓️ $(HtmlEsc $item.season)</span>" } else { '' }
  $displayRegion = if ($item.regionDisplay) { $item.regionDisplay } else { $item.region }
  $locationText = if ($item.location) {
    if ($displayRegion -and ($item.location.ToLowerInvariant().IndexOf($displayRegion.ToLowerInvariant()) -lt 0) -and ($displayRegion -ne 'Various locations')) {
      "$($item.location) · $displayRegion"
    } else { $item.location }
  } else { $displayRegion }
  $locHtml = if ($locationText) { "<div class=""card-location"">📍 $(HtmlEsc $locationText)</div>" } else { '' }
  $includesLabel = if ($isFree) { 'Facilities' } else { 'Includes' }
  $incHtml = if ($item.included) { "<div class=""includes-box""><strong>${includesLabel}:</strong> $(HtmlEsc $item.included)</div>" } else { '' }
  $dressHtml = if ($item.dress) { "<div class=""dress-box""><strong>🧥 What to wear:</strong> $(HtmlEsc $item.dress)</div>" } else { '' }
  $priceDisplay = if ($item.cost) { $item.cost } elseif ($isFree) { 'Free public access' } else { 'See website' }
  $priceHtml = "<div class=""price-box""><span class=""price-sub"">Price</span><span class=""price-tag"">$(HtmlEsc $priceDisplay)</span></div>"
  $linkLabel = if ($item.linkLabel) { $item.linkLabel } else { 'Provider details & booking ↗' }

  return @"
<article class="card" id="activity-$index" data-title="$(HtmlEsc $item.title)" data-region="$(HtmlEsc $item.region)" data-cost="$(HtmlEsc $item.costGroup)">
  <div class="card-img-wrapper">
    <img class="card-img" src="$(HtmlEsc $photo.img)" alt="$(HtmlEsc $alt)" width="960" height="640" loading="lazy" decoding="async" onerror="this.hidden=true;this.parentElement.classList.add('image-unavailable');" />
    <a class="photo-credit" href="$(HtmlEsc $photo.page)" target="_blank" rel="noopener noreferrer">$(HtmlEsc $photo.credit)</a>
    <span class="image-fallback">Photo unavailable</span>
    <span class="card-provider-pill">$(HtmlEsc $item.provider)</span>
  </div>
  <div class="card-body">
    <div class="badge-bar">
      <span class="badge $typeClass">$typeLabel</span>
      <span class="badge badge-category">$(HtmlEsc $item.category)</span>
      $seasonHtml
    </div>
    <h3 class="card-title">$(HtmlEsc $item.title)</h3>
    $locHtml
    $specsHtml
    <p class="card-desc">$(HtmlEsc $item.desc)</p>
    $incHtml
    $dressHtml
    <div class="card-footer">
      $priceHtml
      <a href="$(HtmlEsc $item.url)" target="_blank" rel="noopener noreferrer" class="btn-link">$(HtmlEsc $linkLabel)</a>
    </div>
  </div>
</article>
"@
}

# 3. Pre-render all 111 cards into homepage index.html
$sb = [System.Text.StringBuilder]::new()
for ($i = 0; $i -lt $tours.Count; $i++) {
  [void]$sb.AppendLine((Render-CardHtml $tours[$i] $i))
}
$prerenderBlock = "<!-- PRERENDER_CARDS_START -->`n$($sb.ToString())<!-- PRERENDER_CARDS_END -->"
$html = [regex]::Replace($html, '<!-- PRERENDER_CARDS_START -->.*?<!-- PRERENDER_CARDS_END -->', [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $prerenderBlock }, 'Singleline')

# 4. Build rich JSON-LD @graph for homepage
$itemListElements = for ($i = 0; $i -lt $tours.Count; $i++) {
  $t = $tours[$i]
  [ordered]@{
    '@type' = 'ListItem'
    position = $i + 1
    name = $t.title
    url = "https://estoniaactivities.com/#activity-$i"
  }
}

$homeSchema = [ordered]@{
  '@context' = 'https://schema.org'
  '@graph' = @(
    [ordered]@{
      '@type' = 'WebSite'
      '@id' = 'https://estoniaactivities.com/#website'
      name = 'Estonia Activities'
      alternateName = 'Estonia Activities Directory'
      url = 'https://estoniaactivities.com/'
      description = "Hand-picked directory of $($tours.Count) outdoor activities, guided tours, bog walks, wildlife hides, smoke saunas, and free RMK trails across Estonia."
      inLanguage = 'en'
      potentialAction = [ordered]@{
        '@type' = 'SearchAction'
        target = 'https://estoniaactivities.com/?q={search_term_string}'
        'query-input' = 'required name=search_term_string'
      }
    },
    [ordered]@{
      '@type' = 'Organization'
      '@id' = 'https://estoniaactivities.com/#organization'
      name = 'Estonia Activities'
      url = 'https://estoniaactivities.com/'
      logo = 'https://estoniaactivities.com/favicon.svg'
      sameAs = @('https://www.facebook.com/61596738897897')
    },
    [ordered]@{
      '@type' = 'FAQPage'
      '@id' = 'https://estoniaactivities.com/#faq'
      mainEntity = @(
        [ordered]@{
          '@type' = 'Question'
          name = "When is the best time to visit Estonia's bogs and national parks?"
          acceptedAnswer = [ordered]@{
            '@type' = 'Answer'
            text = "Estonia's bogs are rewarding year-round: spring brings bird migration and Soomaa's Fifth Season floods, summer offers long white nights and bog swimming, autumn brings golden foliage and berry foraging, and winter freezes the wetlands for snowshoeing and kicksledding."
          }
        },
        [ordered]@{
          '@type' = 'Question'
          name = 'Are RMK nature trails in Estonia free to visit?'
          acceptedAnswer = [ordered]@{
            '@type' = 'Answer'
            text = "Yes. Estonia's State Forest Management Centre (RMK) maintains hundreds of free public boardwalks, hiking trails, observation towers, and campfire sites across the country, including Viru Bog, Kakerdaja Bog, and Mukri Bog."
          }
        },
        [ordered]@{
          '@type' = 'Question'
          name = "What is Estonia's Fifth Season in Soomaa?"
          acceptedAnswer = [ordered]@{
            '@type' = 'Answer'
            text = 'The Fifth Season occurs in Soomaa National Park—usually between late March and April—when snowmelt floods the rivers, meadows, and forests, allowing visitors to paddle canoes directly through flooded woodland.'
          }
        },
        [ordered]@{
          '@type' = 'Question'
          name = 'Can I do outdoor activities in Estonia without a car?'
          acceptedAnswer = [ordered]@{
            '@type' = 'Answer'
            text = 'Many guided tours departing from Tallinn and Tartu include round-trip transport to Lahemaa, Kõrvemaa, or Alutaguse. For self-guided trails near Tallinn or regional buses to national parks, check the meeting point listed on each activity card.'
          }
        },
        [ordered]@{
          '@type' = 'Question'
          name = 'Are the tour prices and schedules guaranteed current?'
          acceptedAnswer = [ordered]@{
            '@type' = 'Answer'
            text = 'No. Seasonal openings, weather conditions, and rates can change. Always confirm current dates, availability, and pricing on the linked official provider page before booking or travelling.'
          }
        },
        [ordered]@{
          '@type' = 'Question'
          name = 'How do I suggest a tour or trail?'
          acceptedAnswer = [ordered]@{
            '@type' = 'Answer'
            text = 'Use the Google Form in Suggest a Tour or Trail. Submissions are reviewed manually before being added to the directory so each listing stays verified and accurate.'
          }
        }
      )
    },
    [ordered]@{
      '@type' = 'ItemList'
      '@id' = 'https://estoniaactivities.com/#directory-list'
      name = 'Outdoor Activities, Tours & Trails in Estonia'
      numberOfItems = $tours.Count
      itemListElement = $itemListElements
    }
  )
}

$homeJsonLd = $homeSchema | ConvertTo-Json -Depth 8 -Compress
$jsonLdBlock = "<!-- SEO_JSONLD_START -->`n  <script type=""application/ld+json"">$homeJsonLd</script>`n  <!-- SEO_JSONLD_END -->"
$html = [regex]::Replace($html, '<!-- SEO_JSONLD_START -->.*?<!-- SEO_JSONLD_END -->', [System.Text.RegularExpressions.MatchEvaluator]{ param($m) $jsonLdBlock }, 'Singleline')

[System.IO.File]::WriteAllText($indexPath, $html, $utf8NoBom)
Write-Host "Updated index.html with pre-rendered $($tours.Count) cards + JSON-LD @graph"

# 5. Define 10 Dedicated Static SEO Landing Pages
$guides = @(
  @{
    slug = 'winter'
    shortTitle = 'Winter Activities'
    emoji = '❄️'
    title = '45 Winter Activities in Estonia: Snowshoeing, Huskies & Ice'
    description = 'Compare 45 verified winter tours in Estonia: wolf-track snowshoeing, Siberian husky rides, kicksledding, guided ice fishing & smoke saunas—prices included.'
    h1 = 'Winter Activities & Snow Adventures in Estonia'
    subtitle = 'From wolf-track snowshoe hikes and Siberian husky trails to kicksledding, guided ice fishing, and heated winter eagle hides across Estonia.'
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/0/0a/Haanja_suusamaratoni_rada_Hot%C3%B5m%C3%A4el.jpg/1280px-Haanja_suusamaratoni_rada_Hot%C3%B5m%C3%A4el.jpg'
    heroAlt = 'Snowy winter forest track in Haanja, Estonia'
    intro = 'Winter transforms Estonia into a frozen playground from December through March. Frozen bogs become walkable on snowshoes or kicksleds, lakes open up for ice fishing in Vooremaa and Peipus, and quiet snowy forests offer the best wildlife tracking of the year.'
    tips = @(
      'Best snow & ice window: typically January to early March, though early frosts start in December.'
      'Always confirm ice and snow depth with your local guide a few days ahead—coastal areas thaw faster than Kõrvemaa, Alutaguse, and Southern Estonia.'
      'Wear waterproof boots and warm layered socks; most guided snowshoe, ski, and kicksled tours provide technical gear.'
    )
    filter = { param($t) (($t.season -match 'winter|december|january|february|snow|ice') -or ($t.category -match 'snow|ski|winter|ice|husky') -or ($t.title -match 'winter|snow|ice|kicksled|kick-sled|kickspark|sled|husky|ski')) -and (-not ($t.season -match 'april–october|may–september|may–october|june–august|summer only')) }
  },
  @{
    slug = 'bog-hikes'
    shortTitle = 'Bog Walks & Bogshoeing'
    emoji = '🥾'
    title = '34 Best Bog Walks & Bogshoeing Tours in Estonia (Free + Map)'
    description = 'Compare 34 Estonia bog walks & guided bogshoeing tours—free RMK boardwalks (Viru, Kakerdaja, Mukri) plus off-trail local guides, prices & what to wear.'
    h1 = 'Bog Walks & Guided Bogshoeing in Estonia'
    subtitle = 'Walk free wooden boardwalks across ancient raised bogs or strap on bogshoes with a local guide to explore remote bog pools year-round.'
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/f/f6/Viru_Bog%2C_Parque_Nacional_Lahemaa%2C_Estonia%2C_2012-08-12%2C_DD_07.JPG/1280px-Viru_Bog%2C_Parque_Nacional_Lahemaa%2C_Estonia%2C_2012-08-12%2C_DD_07.JPG'
    heroAlt = 'Boardwalk trail through Viru Bog in Lahemaa National Park, Estonia'
    intro = 'Over a fifth of Estonia is covered by peatlands and ancient raised bogs. You are never more than 10 km from a bog—making bog walking and off-trail bogshoeing the signature Estonian outdoor experience in every season.'
    tips = @(
      'Stick to wooden boardwalks when hiking self-guided—the fragile sphagnum moss recovers very slowly.'
      'Guided bogshoeing lets you safely step off the boardwalk onto soft moss to visit remote bog lakes and swim in summer.'
      'Sunrise and late-afternoon mist create the most atmospheric light in Lahemaa, Kõrvemaa, and Soomaa bogs.'
    )
    filter = { param($t) ($t.title + ' ' + $t.desc + ' ' + $t.category) -match '\bbog|bogshoe|boardwalk|wetland|raba' }
  },
  @{
    slug = 'wildlife'
    shortTitle = 'Wildlife & Bear Hides'
    emoji = '🐻'
    title = '33 Wildlife Watching & Brown Bear Hide Tours in Estonia'
    description = 'Compare 33 verified wildlife tours in Estonia: Alutaguse brown bear hides, wolf & lynx snow tracking, flying squirrels, seal safaris & guided birdwatching.'
    h1 = 'Wildlife Watching & Bear Hides in Estonia'
    subtitle = 'Track wolves and lynx in snow, spend a night in an Alutaguse brown bear hide, spot Baltic seals, or join expert birding guides across Estonia.'
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/9/94/Eurasian_brown_bear_%28Ursus_arctos_arctos%29_female_1.jpg/960px-Eurasian_brown_bear_%28Ursus_arctos_arctos%29_female_1.jpg'
    heroAlt = 'Eurasian brown bear in Estonian forest habitat'
    intro = "Estonia is one of Europe’s best destinations for wild mammal and bird observation, home to healthy populations of Eurasian brown bears, wolves, Eurasian lynx, Siberian flying squirrels, ringed and grey seals, and millions of migratory birds."
    tips = @(
      "Brown bear hide season runs primarily from May through October in Alutaguse (northeastern Estonia)—book well ahead for summer nights."
      "Winter (January–March) is peak time for wolf and lynx snow-tracking tours and heated golden eagle photography hides."
      "Spring (April–May) and autumn (September–October) bring massive bird migrations along Estonia’s western coast and Matsalu National Park."
    )
    filter = { param($t) ($t.category -match 'wildlife|bird') -or (($t.title + ' ' + $t.desc) -match 'bear|lynx|wolf|seal|eagle|bird|wildlife|squirrel') }
  },
  @{
    slug = 'paddling'
    shortTitle = 'Canoeing & Paddling'
    emoji = '🛶'
    title = '43 Canoeing, Kayaking & SUP Tours in Estonia (Prices & Map)'
    description = 'Compare 43 verified canoeing, sea kayaking, bog SUP & boat trips in Estonia—Soomaa Fifth Season floods, Võhandu River & Baltic islands with prices & links.'
    h1 = 'Canoeing, Kayaking & SUP Adventures in Estonia'
    subtitle = "Paddle through Soomaa’s flooded Fifth Season forests, glide across mirror-still bog lakes at sunrise on a SUP, or sea kayak to quiet Baltic islands."
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/76/Kanu-Hafen_Karuskose_an_der_Raudna_im_Soomaa-Nationalpark_in_Estland_-_panoramio.jpg/960px-Kanu-Hafen_Karuskose_an_der_Raudna_im_Soomaa-Nationalpark_in_Estland_-_panoramio.jpg'
    heroAlt = 'Canoe launch at Karuskose in Soomaa National Park, Estonia'
    intro = 'With thousands of kilometers of coastline, slow meandering wilderness rivers, and warm dark-water bog pools, Estonia is built for paddling. Most guided trips include boats, paddles, dry bags, and life jackets.'
    tips = @(
      "Soomaa’s Fifth Season (flooded forest canoeing) usually peaks in late March or April—follow local river levels closely."
      'May to September is prime time for Võhandu River canoeing, Kolga Bay sea kayaking, and sunrise bog lake SUP tours.'
      'Pack a dry change of clothes and a windproof layer—Baltic coastal breezes can cool down quickly even in July.'
    )
    filter = { param($t) ($t.category -match 'canoe|paddl|kayak|sup|boat|watercraft') -or (($t.title + ' ' + $t.desc) -match 'canoe|kayak|paddle|sup|raft') }
  },
  @{
    slug = 'free-trails'
    shortTitle = 'Free RMK Trails'
    emoji = '🌲'
    title = '13 Free RMK Nature Trails in Estonia: Boardwalks, Map & Tips'
    description = 'Explore 13 free RMK Estonia hiking trails & bog boardwalks (Viru, Kakerdaja, Mukri, Oandu, Rõuge)—with parking, accessibility, distances & what to wear.'
    h1 = 'Free Public Nature Trails & RMK Hikes in Estonia'
    subtitle = "No ticket required: explore Estonia’s best free boardwalk bogs, old-growth forests, canyon loops, and official RMK national park trail catalogues."
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/5/50/Oandu_loodusmets.jpg/960px-Oandu_loodusmets.jpg'
    heroAlt = 'Oandu old-growth forest nature trail in Lahemaa National Park, Estonia'
    intro = "Estonia’s Everyman’s Right and the State Forest Management Centre (RMK) make exploring nature effortless and free. Most RMK trails include well-marked boardwalks, observation towers, dry toilets, and public campfire shelters with firewood."
    tips = @(
      'Download the free RMK Loodusega Koos app or check rmk.ee before heading out for current boardwalk maintenance notices.'
      'Viru Bog (Lahemaa) and Mukri Bog are easy half-day loops; Meenikunno and Rõuge make great Southern Estonia day hikes.'
      'Leave no trace and build fires only in designated RMK fire rings (check fire-ban alerts during dry summers).'
    )
    filter = { param($t) $t.costGroup -eq 'Free' }
  },
  @{
    slug = 'tallinn'
    shortTitle = 'Tallinn & Harju'
    emoji = '🏙️'
    title = '31 Outdoor Day Trips & Activities Near Tallinn (With Pickup)'
    description = 'Compare 31 outdoor tours & day trips from Tallinn & Harju: guided bog hikes, husky manor visits, coastal birding, sailing & city bike tours—direct booking.'
    h1 = 'Outdoor Activities & Day Trips Near Tallinn'
    subtitle = 'Escape the city in under an hour—explore guided day tours with Tallinn pickup, coastal birding, husky farms, adventure parks, and Harju bogs.'
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/b/bc/Old_Town_of_Tallinn%2C_Tallinn%2C_Estonia_-_panoramio_%2839%29.jpg/960px-Old_Town_of_Tallinn%2C_Tallinn%2C_Estonia_-_panoramio_%2839%29.jpg'
    heroAlt = 'View of Tallinn Old Town and surroundings in Estonia'
    intro = "You don’t need to travel far from Tallinn to experience wild Estonia. Within 30–60 minutes of Old Town you can walk raised bogs, visit Siberian huskies at Paasiku Dogs Manor, go birdwatching along the coast, or join a small-group nature day trip."
    tips = @(
      "Many guided nature and photography tours include direct pickup from central Tallinn—ideal if you don’t have a rental car."
      'For a quick DIY half-day trip by bus or car, pair Viru Bog or Kõrvemaa trails with a coastal stop.'
      'Book weekend husky hikes and private photo walks a few days ahead during peak summer and December holidays.'
    )
    filter = { param($t) $t.region -eq 'Tallinn & Harju' }
  },
  @{
    slug = 'lahemaa'
    shortTitle = 'Lahemaa & North'
    emoji = '🌲'
    title = '46 Lahemaa National Park & Northern Estonia Tours & Trails'
    description = 'Compare 46 Lahemaa, Kõrvemaa & Northern Estonia adventures: free Viru Bog & Oandu trails, Alutaguse bear hides, seal safaris & sea kayaking—prices & map.'
    h1 = 'Lahemaa & Northern Estonia Outdoor Activities'
    subtitle = "Discover Estonia’s flagship national park, Kõrvemaa pine forests, and Alutaguse wilderness—from free RMK bog boardwalks to bear hides and sea kayaking."
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/d/d3/Forests_around_Soodla_River.jpg/960px-Forests_around_Soodla_River.jpg'
    heroAlt = 'Pine forests and trails around Soodla River in Northern Estonia'
    intro = 'Northern Estonia packs remarkable variety within 45–150 minutes east of Tallinn: the rocky peninsulas and fishing villages of Lahemaa National Park, the sandy eskers and bogs of Kõrvemaa, and the deep bear-and-flying-squirrel forests of Alutaguse.'
    tips = @(
      'Combine free Viru Bog and Oandu Old-Growth Forest trails for a classic self-guided Lahemaa loop.'
      'Kõrvemaa is the closest reliable snow destination to Tallinn in winter for snowshoeing and skiing.'
      "Alutaguse (about 2 hours east of Tallinn) is Estonia’s premier hub for overnight brown bear hides and flying squirrel tours."
    )
    filter = { param($t) $t.region -eq 'Northern Estonia' }
  },
  @{
    slug = 'soomaa'
    shortTitle = 'Soomaa National Park'
    emoji = '🌊'
    title = '16 Soomaa National Park Tours: Canoeing, Bogs & Fifth Season'
    description = 'Compare 16 Soomaa National Park tours & rentals: Fifth Season flooded forest canoeing, guided bogshoeing, beaver safaris & winter kicksledding—direct links.'
    h1 = 'Soomaa National Park Tours & Fifth Season Adventures'
    subtitle = 'Famous for its spring floods, ancient dugouts, and vast raised bogs—browse 16 guided tours, rentals, and wildlife trips in Soomaa.'
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/76/Kanu-Hafen_Karuskose_an_der_Raudna_im_Soomaa-Nationalpark_in_Estland_-_panoramio.jpg/960px-Kanu-Hafen_Karuskose_an_der_Raudna_im_Soomaa-Nationalpark_in_Estland_-_panoramio.jpg'
    heroAlt = 'Canoes along the Raudna River at Karuskose in Soomaa National Park'
    intro = 'Located between Pärnu and Viljandi, Soomaa ("Land of Bogs") is Estonia''s wild heartland—famous for its UNESCO-recognized dugout canoe heritage, evening beaver safaris, winter kicksledding, and the spring Fifth Season when snowmelt floods the forest.'
    tips = @(
      'Guided bogshoeing and canoe trips run with experienced local operators based right inside the park.'
      'Fifth Season flood dates shift every year depending on snowpack—spring (late March to April) is the classic window.'
      'Soomaa is easiest reached by car (about 2 hours from Tallinn or 45 minutes from Pärnu/Viljandi).'
    )
    filter = { param($t) ($t.location + ' ' + $t.title + ' ' + $t.desc) -match 'soomaa' }
  },
  @{
    slug = 'saaremaa'
    shortTitle = 'Saaremaa & Islands'
    emoji = '🏝️'
    title = '24 Things to Do in Saaremaa & Estonian Islands (Tours & Map)'
    description = 'Explore 24 verified Saaremaa, Muhu & Hiiumaa activities: Kuressaare Castle, Angla craft workshops, sea kayaking, wildlife & island trails with direct links.'
    h1 = 'Saaremaa & Estonian Islands Activities'
    subtitle = 'Slow down to island tempo—join traditional craft workshops at Angla Windmill Park, explore Kuressaare Castle, and spot coastal wildlife.'
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/c/ca/Kuressaare-linnus%2C_2010.jpg/960px-Kuressaare-linnus%2C_2010.jpg'
    heroAlt = 'Historic Kuressaare Castle on Saaremaa Island, Estonia'
    intro = "Estonia’s 2,317 Baltic islands—led by Saaremaa, Muhu, and Hiiumaa—offer juniper-scented coastlines, medieval stone fortifications, heritage windmills, and rich marine birdlife."
    tips = @(
      'Book your Virtsu–Kuivastu ferry ticket online in advance on summer weekends to skip the queue.'
      "Winter brings rare Steller’s Eider sea-duck flocks to Saaremaa’s ice-free western shores."
      'Allow at least 2 days to pair heritage museums and craft workshops with coastal trails.'
    )
    filter = { param($t) ($t.location + ' ' + $t.title + ' ' + $t.desc) -match 'saaremaa|kuressaare|hiiumaa|muhu|island' }
  },
  @{
    slug = 'southern-estonia'
    shortTitle = 'Tartu & South Estonia'
    emoji = '🔥'
    title = '22 Tartu & Southern Estonia Tours: Smoke Saunas & Nature'
    description = 'Compare 22 Tartu, Võrumaa & Southern Estonia activities: UNESCO Mooska smoke sauna, Rõuge valley hikes, Võhandu canoeing & ice fishing—direct local guides.'
    h1 = 'Tartu, Võrumaa & Southern Estonia Activities'
    subtitle = "Rolling hills, deep sandstone valleys, river paddling, and Võrumaa’s UNESCO-listed smoke sauna tradition."
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/9/95/Hinni_kanjon.jpg/960px-Hinni_kanjon.jpg'
    heroAlt = 'Hinni sandstone canyon on the Rõuge Primeval Valley trail in Southern Estonia'
    intro = "Unlike northern Estonia’s flat coastal plains, Southern Estonia unfolds in hilly Haanja uplands, sandstone valleys in Rõuge, the winding Võhandu River, and the living cultural traditions of Võrumaa and Setomaa."
    tips = @(
      'Book the UNESCO Smoke Sauna experience at Mooska Farm well ahead—heating a traditional smoke sauna takes 6–8 hours.'
      'Rõuge Primeval Valley and Meenikunno Bog are top free hiking stops in Võrumaa and Põlvamaa.'
      'In winter, Haanja and Otepää hold snow longer and deeper than almost anywhere else in Estonia.'
    )
    filter = { param($t) $t.region -eq 'Tartu & Southern Estonia' }
  },
  @{
    slug = 'eastern-estonia'
    shortTitle = 'Lake Peipus & East'
    emoji = '🧭'
    title = '11 Lake Peipus, Onion Route & Ida-Virumaa Tours in Estonia'
    description = 'Book 11 unique Eastern Estonia adventures: Lake Peipus winter karakatitsa safaris, Aidu Quarry boat & 4x4 tours, Onion Route & underground mining museum.'
    h1 = 'Lake Peipus, Onion Route & Ida-Virumaa Activities'
    subtitle = 'Ride homemade karakatitsa ice-vehicles on frozen Lake Peipus, cruise turquoise Aidu Quarry canals, or descend into real underground mines in Kohtla-Nõmme.'
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/7/76/Kanu-Hafen_Karuskose_an_der_Raudna_im_Soomaa-Nationalpark_in_Estland_-_panoramio.jpg/960px-Kanu-Hafen_Karuskose_an_der_Raudna_im_Soomaa-Nationalpark_in_Estland_-_panoramio.jpg'
    heroAlt = 'Waterways and outdoor adventures in Eastern Estonia'
    intro = "Eastern Estonia blends industrial heritage with wild lakeshore culture—from Old Believer villages and samovar tea along Lake Peipus’s Onion Route (Sibulatee) to the turquoise flooded trenches of Aidu Quarry and Kohtla-Nõmme’s underground mining museum."
    tips = @(
      'Lake Peipus karakatitsa ice-vehicle safaris depend strictly on safe lake ice (typically January–March)—book flexibly and check conditions.'
      'Aidu Quarry boat trips and SUP rentals run in the warmer months (May–September), while 4x4 quarry safaris and underground mine tours operate year-round.'
      'Combine Kohtla-Nõmme Mining Museum and Aidu Quarry in one Ida-Virumaa day trip (they are only ~10 minutes apart by car).'
    )
    filter = { param($t) $t.region -eq 'Eastern Estonia' }
  },
  @{
    slug = 'haapsalu'
    shortTitle = 'Haapsalu & Matsalu'
    emoji = '🌊'
    title = '13 Things to Do in Haapsalu & Matsalu National Park, Estonia'
    description = 'Explore 13 Haapsalu, Läänemaa & Matsalu National Park activities: Haapsalu Episcopal Castle, Railway Museum, Matsalu birdwatching boat tours & local wildlife.'
    h1 = 'Things to Do in Haapsalu & Matsalu National Park'
    subtitle = "Combine Haapsalu’s medieval Episcopal Castle, wooden seaside promenade, and Railway Museum with world-class birdwatching and boat trips in Matsalu National Park."
    heroImg = 'https://thumb.wikimedia.org/wikipedia/commons/thumb/e/ea/Haapsalu_promenaad.jpg/1280px-Haapsalu_promenaad.jpg'
    heroAlt = 'Seaside wooden promenade and bay view in Haapsalu, Western Estonia'
    intro = "Haapsalu—Estonia’s charming wooden seaside resort town—is just 1.5 hours from Tallinn and sits right beside Matsalu National Park, one of Northern Europe’s premier wetland reserves for migratory birds."
    tips = @(
      'Spring (April–May) and autumn (September–October) bring hundreds of thousands of migratory birds to Matsalu Bay and Silma Nature Reserve.'
      "Haapsalu Episcopal Castle’s courtyard is free to stroll daily (07:00–22:00), while the castle museum, Railway Museum, and Old Town cafes make an easy weekend base."
      'Driving from Tallinn takes ~1h 30m (stop by Rummu Submerged Quarry along the way), or take a direct regional bus from Tallinn Coach Station.'
    )
    filter = { param($t) ($t.location + ' ' + $t.title + ' ' + $t.desc + ' ' + $t.meeting) -match 'haapsalu|läänemaa|matsalu|saastna|silma' }
  },
  @{
    slug = 'fishing'
    shortTitle = 'Fishing & Ice Fishing'
    emoji = '🎣'
    title = '12 Guided Fishing & Ice Fishing Trips in Estonia (Prices)'
    description = 'Compare 12 verified fishing trips in Estonia: coastal sea trout wading, salmon & fly fishing, motorboat charters, winter ice fishing & crayfishing guides.'
    h1 = 'Guided Fishing & Ice Fishing Trips in Estonia'
    subtitle = "Cast for wild Baltic sea trout along Estonia’s rocky northern coast, boat-fish Lake Peipus and Võrtsjärv, or drill into winter ice for perch with local guides."
    heroImg = 'https://www.estfish.ee/photos/Varustus%20-%20Kalast%20kahe%20tipuga%20-%202020%20-%20foto%20Robert%20Lang-0713_large.jpg'
    heroAlt = 'Spinning rod and reel on the Estonian Baltic coast (EstFish)'
    intro = "Estonia’s 3,800 km coastline, clear coastal rivers, and vast inland lakes (Lake Peipus and Võrtsjärv) offer year-round sport fishing—from spring and autumn sea trout wading to summer pike/zander boat charters and winter perch ice fishing."
    tips = @(
      'Coastal sea trout season peaks in spring (April–May) and autumn (October–December); winter ice fishing on Pärnu Bay, Lake Peipus, and Vooremaa runs January–March when ice is safe.'
      'Most guided EstFish and Fishing Trips Estonia packages include your day fishing licence, guide or boat, and lunch—confirm whether wading gear is included or rented separately.'
      "Check Estonia’s official recreational fishing rights (kalaluba.ee) if planning any self-guided angling outside a guided tour."
    )
    filter = { param($t) ($t.category -match 'fish|crayfish') -or (($t.provider -match 'EstFish|Fishing Trips Estonia') -and ($t.title -notmatch 'Seal|Wild Catering')) }
  }
)

# Shared footer links HTML for landing pages
$footerGuidesHtml = ($guides | ForEach-Object { "<a href=""/$($_.slug)/"">$(HtmlEsc $_.shortTitle)</a>" }) -join "`n      "

# Build each landing page
$sitemapEntries = [System.Collections.Generic.List[string]]::new()
$sitemapEntries.Add(@"
  <url>
    <loc>https://estoniaactivities.com/</loc>
    <lastmod>$today</lastmod>
    <changefreq>weekly</changefreq>
    <priority>1.0</priority>
  </url>
"@)

foreach ($g in $guides) {
  $matched = [System.Collections.Generic.List[object]]::new()
  for ($i = 0; $i -lt $tours.Count; $i++) {
    if (& $g.filter $tours[$i]) {
      $matched.Add([pscustomobject]@{ Tour = $tours[$i]; Index = $i })
    }
  }

  $freeCount = ($matched | Where-Object { $_.Tour.costGroup -eq 'Free' }).Count
  $paidCount = $matched.Count - $freeCount

  $cardsSb = [System.Text.StringBuilder]::new()
  foreach ($m in $matched) {
    [void]$cardsSb.AppendLine((Render-CardHtml $m.Tour $m.Index))
  }

  $relatedHtml = ($guides | Where-Object { $_.slug -ne $g.slug } | ForEach-Object {
    "<a class=""guide-chip"" href=""/$($_.slug)/"">$($_.emoji) $(HtmlEsc $_.shortTitle)</a>"
  }) -join "`n        "

  $tipsHtml = ($g.tips | ForEach-Object { "<li>$(HtmlEsc $_)</li>" }) -join "`n          "

  $pageUrl = "https://estoniaactivities.com/$($g.slug)/"
  $listItems = for ($p = 0; $p -lt $matched.Count; $p++) {
    [ordered]@{
      '@type' = 'ListItem'
      position = $p + 1
      name = $matched[$p].Tour.title
      url = "$pageUrl#activity-$($matched[$p].Index)"
    }
  }

  $pageSchema = [ordered]@{
    '@context' = 'https://schema.org'
    '@graph' = @(
      [ordered]@{
        '@type' = 'CollectionPage'
        '@id' = "$pageUrl#webpage"
        url = $pageUrl
        name = $g.title
        description = $g.description
        inLanguage = 'en'
        isPartOf = [ordered]@{ '@id' = 'https://estoniaactivities.com/#website' }
      },
      [ordered]@{
        '@type' = 'BreadcrumbList'
        itemListElement = @(
          [ordered]@{ '@type' = 'ListItem'; position = 1; name = 'Home'; item = 'https://estoniaactivities.com/' },
          [ordered]@{ '@type' = 'ListItem'; position = 2; name = $g.shortTitle; item = $pageUrl }
        )
      },
      [ordered]@{
        '@type' = 'ItemList'
        name = $g.h1
        numberOfItems = $matched.Count
        itemListElement = $listItems
      }
    )
  } | ConvertTo-Json -Depth 8 -Compress

  $pageHtml = @"
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>$(HtmlEsc $g.title)</title>
  <meta name="description" content="$(HtmlEsc $g.description)" />
  <meta name="robots" content="index, follow, max-image-preview:large" />
  <meta name="theme-color" content="#0b3b2c" />
  <link rel="canonical" href="$pageUrl" />
  <link rel="icon" type="image/svg+xml" href="/favicon.svg" />

  <!-- Google Analytics 4 -->
  <script async src="https://www.googletagmanager.com/gtag/js?id=G-J3R0EXVBQL"></script>
  <script>
    window.dataLayer = window.dataLayer || [];
    function gtag(){dataLayer.push(arguments);}
    gtag('js', new Date());
    gtag('config', 'G-J3R0EXVBQL');
  </script>

  <meta property="og:type" content="website" />
  <meta property="og:site_name" content="Estonia Activities" />
  <meta property="og:locale" content="en_US" />
  <meta property="og:url" content="$pageUrl" />
  <meta property="og:title" content="$(HtmlEsc $g.title)" />
  <meta property="og:description" content="$(HtmlEsc $g.description)" />
  <meta property="og:image" content="$(HtmlEsc $g.heroImg)" />
  <meta property="og:image:alt" content="$(HtmlEsc $g.heroAlt)" />

  <meta name="twitter:card" content="summary_large_image" />
  <meta name="twitter:title" content="$(HtmlEsc $g.title)" />
  <meta name="twitter:description" content="$(HtmlEsc $g.description)" />
  <meta name="twitter:image" content="$(HtmlEsc $g.heroImg)" />

  <script type="application/ld+json">$pageSchema</script>

  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Plus+Jakarta+Sans:wght@400;500;600;700;800&display=swap" rel="stylesheet">
  <style>
    :root {
      --primary: #0b3b2c;
      --primary-hover: #145943;
      --accent: #e5a93c;
      --accent-soft: #fcf8ee;
      --bg: #f5f4f0;
      --surface: #ffffff;
      --text: #191c1b;
      --text-muted: #5e6b66;
      --border: #e3e2dc;
      --border-light: #ecebe6;
      --free-tag: #106346;
      --free-bg: #e6f4ee;
      --paid-tag: #005a9e;
      --paid-bg: #e5f1fb;
      --shadow-sm: 0 2px 8px rgba(11, 59, 44, 0.04);
      --shadow: 0 10px 30px rgba(11, 59, 44, 0.08);
      --shadow-hover: 0 18px 40px rgba(11, 59, 44, 0.14);
      --radius: 16px;
      --radius-sm: 10px;
    }
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      font-family: "Plus Jakarta Sans", -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, Helvetica, Arial, sans-serif;
      background-color: var(--bg);
      color: var(--text);
      line-height: 1.6;
      -webkit-font-smoothing: antialiased;
    }
    header {
      background: rgba(255, 255, 255, 0.95);
      backdrop-filter: blur(10px);
      border-bottom: 1px solid var(--border);
      position: sticky;
      top: 0;
      z-index: 1000;
    }
    .nav-container {
      max-width: 1320px;
      margin: 0 auto;
      padding: 1rem 2rem;
      display: flex;
      justify-content: space-between;
      align-items: center;
      gap: 1rem;
    }
    .logo {
      font-size: 1.35rem;
      font-weight: 800;
      color: var(--primary);
      text-decoration: none;
      display: flex;
      align-items: center;
      gap: 0.6rem;
    }
    .logo-badge {
      background: var(--free-bg);
      color: var(--primary);
      font-size: 0.7rem;
      font-weight: 700;
      padding: 0.2rem 0.5rem;
      border-radius: 6px;
      text-transform: uppercase;
    }
    nav { display: flex; align-items: center; gap: 1.25rem; flex-wrap: wrap; }
    nav a { color: var(--text); text-decoration: none; font-weight: 600; font-size: 0.9rem; }
    nav a:hover { color: var(--primary-hover); }
    .btn-submit {
      background: var(--primary);
      color: #fff !important;
      padding: 0.55rem 1.15rem;
      border-radius: 30px;
      font-weight: 700;
    }
    .hero {
      position: relative;
      overflow: hidden;
      color: #fff;
      padding: 4.25rem 1.5rem 4.75rem;
      background: linear-gradient(rgba(6, 35, 26, 0.68), rgba(6, 35, 26, 0.82)), url('$(HtmlEsc $g.heroImg)') center/cover no-repeat;
    }
    .hero-inner { max-width: 1100px; margin: 0 auto; }
    .breadcrumb {
      font-size: 0.85rem;
      margin-bottom: 1rem;
      color: #d1e7dd;
      font-weight: 600;
    }
    .breadcrumb a { color: #fff; text-decoration: none; }
    .breadcrumb a:hover { text-decoration: underline; }
    .hero h1 {
      font-size: clamp(2rem, 4.4vw, 3.2rem);
      font-weight: 800;
      letter-spacing: -0.8px;
      line-height: 1.15;
      margin-bottom: 1rem;
    }
    .hero p { font-size: 1.1rem; max-width: 780px; opacity: 0.95; margin-bottom: 1.4rem; }
    .hero-stats { display: flex; flex-wrap: wrap; gap: 0.65rem; }
    .stat-pill {
      background: rgba(255, 255, 255, 0.16);
      border: 1px solid rgba(255, 255, 255, 0.28);
      padding: 0.35rem 0.9rem;
      border-radius: 20px;
      font-size: 0.84rem;
      font-weight: 700;
    }
    .main-container { max-width: 1320px; margin: 0 auto; padding: 2.5rem 2rem 5rem; }
    .intro-card {
      background: var(--surface);
      border: 1px solid var(--border);
      border-left: 5px solid var(--primary);
      border-radius: var(--radius);
      padding: 1.8rem 2rem;
      margin-bottom: 2rem;
      box-shadow: var(--shadow-sm);
    }
    .intro-card p { font-size: 1rem; color: #334155; margin-bottom: 1rem; }
    .intro-card h2 { font-size: 1.15rem; color: var(--primary); margin-bottom: 0.5rem; font-weight: 800; }
    .intro-card ul { padding-left: 1.25rem; color: #334155; font-size: 0.94rem; display: grid; gap: 0.35rem; }
    .filter-bar {
      display: flex;
      justify-content: space-between;
      align-items: center;
      flex-wrap: wrap;
      gap: 1rem;
      margin-bottom: 1.75rem;
      padding-bottom: 1rem;
      border-bottom: 1.5px solid var(--border);
    }
    .filter-bar h2 { font-size: 1.7rem; color: var(--primary); font-weight: 800; }
    .search-inline {
      padding: 0.7rem 1rem;
      border: 1.5px solid var(--border);
      border-radius: var(--radius-sm);
      min-width: 260px;
      font-family: inherit;
      font-size: 0.92rem;
    }
    .directory-grid {
      display: grid;
      grid-template-columns: repeat(auto-fill, minmax(min(100%, 380px), 1fr));
      gap: 2rem;
    }
    .card {
      min-width: 0;
      background: var(--surface);
      border-radius: var(--radius);
      border: 1px solid var(--border);
      box-shadow: var(--shadow-sm);
      display: flex;
      flex-direction: column;
      overflow: hidden;
      transition: transform 0.25s ease, box-shadow 0.25s ease;
    }
    .card:hover { transform: translateY(-4px); box-shadow: var(--shadow-hover); }
    .card-img-wrapper { position: relative; width: 100%; height: 220px; overflow: hidden; background: #e2e8f0; }
    .card-img { width: 100%; height: 100%; object-fit: cover; }
    .image-fallback { display: none; position: absolute; inset: 0; place-items: center; color: #475569; font-weight: 700; }
    .image-unavailable .image-fallback { display: grid; }
    .image-unavailable .photo-credit { display: none; }
    .photo-credit {
      position: absolute; right: 8px; bottom: 8px; left: 8px; padding: 0.3rem 0.5rem;
      border-radius: 6px; color: #fff; background: rgba(11, 28, 20, 0.82);
      font-size: 0.68rem; text-align: right; text-decoration: none;
    }
    .card-provider-pill {
      position: absolute; top: 12px; left: 12px; background: rgba(11, 59, 44, 0.92);
      color: #fff; font-size: 0.74rem; font-weight: 700; padding: 0.3rem 0.75rem; border-radius: 20px;
    }
    .card-body { padding: 1.5rem; display: flex; flex-direction: column; flex-grow: 1; }
    .badge-bar { display: flex; gap: 0.45rem; flex-wrap: wrap; margin-bottom: 0.85rem; }
    .badge { font-size: 0.72rem; padding: 0.25rem 0.65rem; border-radius: 20px; font-weight: 700; text-transform: uppercase; }
    .badge-paid { background: var(--paid-bg); color: var(--paid-tag); }
    .badge-free { background: var(--free-bg); color: var(--free-tag); }
    .badge-category { background: #edf2f7; color: #4a5568; }
    .badge-season { background: #fef3c7; color: #92400e; }
    .card-title { font-size: 1.25rem; font-weight: 800; margin-bottom: 0.4rem; color: var(--primary); line-height: 1.25; }
    .card-location { font-size: 0.88rem; color: var(--text-muted); margin-bottom: 0.9rem; font-weight: 600; }
    .specs-grid {
      display: grid; grid-template-columns: repeat(2, minmax(0, 1fr)); gap: 0.65rem 0.85rem;
      background: #f8fafc; border: 1px solid var(--border-light); border-radius: var(--radius-sm);
      padding: 0.85rem 0.95rem; margin-bottom: 1rem; font-size: 0.82rem;
    }
    .spec-item { min-width: 0; display: flex; flex-direction: column; }
    .spec-label { font-weight: 700; color: #64748b; font-size: 0.7rem; text-transform: uppercase; }
    .spec-val { color: #0f172a; font-weight: 600; white-space: normal; overflow-wrap: anywhere; line-height: 1.35; margin-top: 0.15rem; }
    .card-desc { font-size: 0.92rem; color: #334155; margin-bottom: 1.1rem; flex-grow: 1; }
    .includes-box {
      font-size: 0.82rem; color: #0b3b2c; background: #f0fdf4; border-left: 3.5px solid #16a34a;
      padding: 0.55rem 0.75rem; border-radius: 6px; margin-bottom: 0.75rem;
    }
    .dress-box {
      font-size: 0.82rem; color: #5c3d06; background: #fcf8ee; border-left: 3.5px solid var(--accent);
      padding: 0.55rem 0.75rem; border-radius: 6px; margin-bottom: 1.1rem;
    }
    .card-footer {
      border-top: 1.5px solid var(--border-light); padding-top: 1rem;
      display: flex; justify-content: space-between; align-items: center; gap: 0.75rem; flex-wrap: wrap;
    }
    .price-box { display: flex; flex-direction: column; }
    .price-sub { font-size: 0.7rem; color: var(--text-muted); text-transform: uppercase; font-weight: 700; }
    .price-tag { font-weight: 800; font-size: 1.08rem; color: var(--primary); }
    .btn-link {
      background: var(--primary); color: #fff; text-decoration: none; padding: 0.6rem 1.2rem;
      border-radius: 30px; font-size: 0.85rem; font-weight: 700;
    }
    .btn-link:hover { background: var(--primary-hover); }
    .related-section {
      margin-top: 3.5rem;
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: var(--radius);
      padding: 1.75rem;
    }
    .related-section h2 { font-size: 1.25rem; color: var(--primary); font-weight: 800; margin-bottom: 1rem; }
    .guides-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(210px, 1fr)); gap: 0.65rem; }
    .guide-chip {
      display: block; padding: 0.65rem 0.95rem; background: var(--bg); border: 1px solid var(--border);
      border-radius: var(--radius-sm); color: var(--primary); text-decoration: none; font-size: 0.86rem; font-weight: 700;
    }
    .guide-chip:hover { background: var(--free-bg); border-color: var(--primary); }
    footer {
      background: #06231a; color: #94a3b8; text-align: center; padding: 3rem 2rem; margin-top: 4rem; font-size: 0.9rem;
    }
    footer a { color: var(--accent); text-decoration: none; font-weight: 600; }
    footer a:hover { text-decoration: underline; }
    .footer-guides { max-width: 1000px; margin: 0 auto 1.25rem; display: flex; flex-wrap: wrap; justify-content: center; gap: 0.5rem 1.1rem; font-size: 0.85rem; }
    @media (max-width: 720px) {
      header { position: static; }
      .nav-container { flex-direction: column; padding: 0.75rem 1rem; gap: 0.5rem; }
      nav { justify-content: center; gap: 0.65rem 1rem; }
      .hero { padding: 2.25rem 1rem 2.5rem; }
      .hero p { font-size: 0.96rem; margin-bottom: 1rem; }
      .intro-card { padding: 1.15rem 1.2rem; margin-bottom: 1.25rem; }
      .main-container { padding: 1.25rem 1rem 3.5rem; }
      .directory-grid { grid-template-columns: 1fr; }
    }
  </style>
</head>
<body>
  <header>
    <div class="nav-container">
      <a href="/" class="logo">🌲 Estonia Activities <span class="logo-badge">Directory</span></a>
      <nav>
        <a href="/">All $($tours.Count) Activities</a>
        <a href="/#activityMapSection">Interactive Map</a>
        <a href="/#faq">FAQ</a>
        <a href="/#submit" class="btn-submit">+ Suggest Tour</a>
      </nav>
    </div>
  </header>

  <section class="hero">
    <div class="hero-inner">
      <nav class="breadcrumb" aria-label="Breadcrumb">
        <a href="/">Home</a> &rsaquo; <span>$(HtmlEsc $g.shortTitle)</span>
      </nav>
      <h1>$($g.emoji) $(HtmlEsc $g.h1)</h1>
      <p>$(HtmlEsc $g.subtitle)</p>
      <div class="hero-stats">
        <span class="stat-pill">$($matched.Count) curated listings</span>
        $(if ($freeCount -gt 0) { "<span class=""stat-pill"">$freeCount free public trails</span>" })
        $(if ($paidCount -gt 0) { "<span class=""stat-pill"">$paidCount guided tours &amp; rentals</span>" })
        <a href="/#activityMapSection" class="stat-pill" style="color:#fff;text-decoration:none;">🗺️ View on interactive map &rarr;</a>
      </div>
    </div>
  </section>

  <main class="main-container">
    <section class="intro-card">
      <p>$(HtmlEsc $g.intro)</p>
      <h2>Practical Planning Tips</h2>
      <ul>
        $tipsHtml
      </ul>
    </section>

    <div class="filter-bar">
      <h2 id="listHeading">$($matched.Count) $(HtmlEsc $g.shortTitle) in Estonia</h2>
      <input type="search" id="guideSearch" class="search-inline" placeholder="Filter these $($matched.Count) activities..." aria-label="Filter activities on this page" />
    </div>

    <div class="directory-grid" id="guideGrid">
$($cardsSb.ToString())
    </div>

    <section class="related-section" aria-label="More Estonia activity guides">
      <h2>Explore More Estonia Guides</h2>
      <div class="guides-grid">
        <a class="guide-chip" href="/">🗺️ All $($tours.Count) Activities &amp; Map</a>
        $relatedHtml
      </div>
    </section>
  </main>

  <footer>
    <nav class="footer-guides" aria-label="Activity guides">
      <a href="/">Home (All $($tours.Count))</a>
      $footerGuidesHtml
    </nav>
    <p>&copy; 2026–2027 Estonia Activities Directory · <a href="https://www.facebook.com/61596738897897" target="_blank" rel="noopener noreferrer">Facebook</a> · <a href="/sitemap.xml">Sitemap</a></p>
  </footer>

  <script>
    const input = document.getElementById('guideSearch');
    const cards = Array.from(document.querySelectorAll('#guideGrid .card'));
    const heading = document.getElementById('listHeading');
    const baseTitle = $(ConvertTo-Json $g.shortTitle);
    if (input) {
      input.addEventListener('input', () => {
        const q = input.value.trim().toLowerCase();
        let shown = 0;
        cards.forEach(card => {
          const ok = !q || card.textContent.toLowerCase().includes(q);
          card.style.display = ok ? '' : 'none';
          if (ok) shown++;
        });
        heading.textContent = shown + ' ' + baseTitle + ' in Estonia';
      });
    }
    document.addEventListener('click', (e) => {
      const link = e.target.closest('a.btn-link');
      if (!link || typeof gtag !== 'function') return;
      const card = link.closest('.card');
      gtag('event', 'provider_click', {
        activity_title: card ? (card.getAttribute('data-title') || '') : '',
        region: card ? (card.getAttribute('data-region') || '') : '',
        outbound_url: link.href
      });
    });
  </script>
</body>
</html>
"@

  $dirPath = Join-Path $repoRoot $g.slug
  if (-not (Test-Path $dirPath)) {
    [void](New-Item -ItemType Directory -Path $dirPath)
  }
  [System.IO.File]::WriteAllText((Join-Path $dirPath 'index.html'), $pageHtml, $utf8NoBom)
  Write-Host "Generated /$($g.slug)/index.html ($($matched.Count) activities)"

  $sitemapEntries.Add(@"
  <url>
    <loc>$pageUrl</loc>
    <lastmod>$today</lastmod>
    <changefreq>weekly</changefreq>
    <priority>0.85</priority>
  </url>
"@)
}

# 6. Write updated sitemap.xml
$sitemapXml = @"
<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
$($sitemapEntries -join "`n")
</urlset>
"@
[System.IO.File]::WriteAllText($sitemapPath, $sitemapXml, $utf8NoBom)
Write-Host "Updated sitemap.xml with $($sitemapEntries.Count) URLs (lastmod: $today)"
