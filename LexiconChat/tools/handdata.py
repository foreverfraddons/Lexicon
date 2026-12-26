# Hand-made translation tables for Lexicon (these beat the dictionaries).
# Rows: english | spanish | portuguese (BR) | french | german
# "/" separates variants: the FIRST variant is what Lexicon writes, every variant is understood.
LANGS = ["es", "pt", "fr", "de"]

CORE = r"""
trainer|entrenador/instructor|treinador/instrutor|maître/entraîneur|lehrer/ausbilder
teacher|maestro/profesor|professor|professeur|lehrer
vendor|vendedor/mercader|vendedor/mercador|marchand/vendeur|händler
bank|banco|banco|banque|bank
auction house|casa de subastas/subasta|casa de leilões/leilão|hôtel des ventes/hdv|auktionshaus/ah
mailbox|buzón|caixa de correio|boîte aux lettres|briefkasten
inn|posada|estalagem|auberge|gasthaus
innkeeper|tabernero/posadero|taverneiro/estalajadeiro|aubergiste|gastwirt
flight master|maestro de vuelo|mestre de voo|maître de vol|flugmeister
hearthstone|piedra de hogar|pedra de regresso|pierre de foyer|ruhestein
wolf|lobo|lobo|loup|wolf
spell|hechizo|feitiço|sort|zauber
talent|talento|talento|talent|talent
profession|profesión|profissão|métier|beruf
herb|hierba|erva|herbe|kraut
ore|mineral|minério|minerai|erz
leather|cuero|couro|cuir|leder
cloth|tela|tecido|tissu|stoff
potion|poción|poção|potion|trank
key|llave|chave|clé|schlüssel
map|mapa|mapa|carte|karte
cave|cueva|caverna|grotte|höhle
village|pueblo/aldea|vila/aldeia|village|dorf
camp|campamento|acampamento|camp|lager
very well|muy bien|muito bem|très bien|sehr gut
the|el/la/los/las|o/a/os/as|le/la/les|der/die/das/den/dem/des
a|un/una|um/uma|un/une|ein/eine/einen/einem/einer
an|un/una|um/uma|un/une|ein/eine
and|y/e|e|et|und
or|o/u|ou|ou|oder
but|pero|mas/porém|mais|aber
of|de/del|de/do/da/dos/das|de/du/des|von/vom
to|a/al|para/pra/pro|à/au/aux|zu/zum/zur/nach
in|en|em/no/na/nos/nas|dans|in/im
on|en/sobre|em/sobre|sur|auf
at|en|em|à|bei/an/am
with|con|com|avec|mit
without|sin|sem|sans|ohne
for|para/por|para/por|pour|für
from|de/desde|de/desde|de/depuis|von/aus
about|sobre/de|sobre|sur/de|über
after|después|depois|après|nach/danach
before|antes|antes|avant|vor/vorher
is|es/está|é/está/tá|est|ist
are|son/están|são/estão|sont|sind
was|era/estaba/fue|era/estava/foi/tava|était|war
i|yo|eu|je|ich
you|tú/tu/usted/vos|você/vc/tu/voce|tu/vous/toi|du/dich/dir
he|él|ele|il|er
she|ella|ela|elle|sie
we|nosotros/nosotras|nós/nos|nous/on|wir
they|ellos/ellas|eles/elas|ils/elles|sie
me|me/mí|me/mim|me/moi|mich/mir
my|mi/mis|meu/minha/meus/minhas|mon/ma/mes|mein/meine/meinen/meinem/meiner
your|tu/tus|seu/sua/teu/tua/seus/suas|ton/ta/tes/votre/vos|dein/deine/deinen/deinem/euer/eure
our|nuestro/nuestra/nuestros|nosso/nossa/nossos|notre/nos|unser/unsere/unseren
it|lo/eso|isso|ça/ca|es
this|este/esta/esto|este/esta/isto/esse/essa/isso|ce/cette/ceci/cet|dies/diese/dieser/dieses
that|que/ese/esa/eso|que/aquele/aquilo|que/qui/cela|dass/das
these|estos/estas|estes/estas/esses|ces|diese
what|qué/que|o que/que|quoi/quel/quelle|was
who|quién/quien|quem|qui|wer
where|dónde/donde|onde/cadê/cade|où/ou|wo
when|cuándo/cuando|quando|quand|wann/wenn
why|por qué/porqué|por que/pq/porque|pourquoi/pk|warum/wieso
how|cómo/como|como|comment|wie
yes|sí|sim|oui/ouais/ui|ja/jo/jap
no|no|não/nao|non|nein/nö
not|no|não/nao|pas/ne|nicht/net
ok|vale/dale|beleza/blz|d'accord/dac|okay/ok
please|por favor/porfa/porfavor/pf/plis|por favor/pfv/pf/pfvr|s'il te plaît/stp/svp/sil te plait|bitte/bt/pls
thanks|gracias/grax/grs|obrigado/obrigada/vlw/valeu/obg/brigado|merci/mrc/mci|danke/thx/dankeschön
hello|hola/buenas|olá/oi/ola/eae|salut/bonjour/slt/coucou/cc/yo|hallo/hi/moin/servus/huhu
bye|adiós/adios/chao/chau|tchau/flw/falou|au revoir/bye/ciao|tschüss/tschüs/ciao/bb
good|bueno/buena/buen|bom/boa|bon/bonne|gut/gute/guten/guter
bad|malo/mala/mal|ruim/mau/má|mauvais/mauvaise|schlecht
well|bien|bem|bien|gut
very|muy|muito|très|sehr
more|más/mas|mais|plus|mehr
less|menos|menos|moins|weniger
much|mucho/mucha|muito/muita|beaucoup|viel
many|muchos/muchas|muitos/muitas|beaucoup de|viele
little|poco/poca|pouco/pouca|peu|wenig
all|todo/todos/todas/toda|todo/todos/todas/tudo/toda|tout/tous/toutes/toute|alle/alles
now|ahora/ya|agora/ja|maintenant/mtn|jetzt/grad/gerade
later|luego/después|depois/mais tarde|plus tard|später
soon|pronto|logo/já já|bientôt|bald/gleich
today|hoy|hoje|aujourd'hui/ajd|heute
tomorrow|mañana/manana|amanhã/amanha|demain|morgen
yesterday|ayer|ontem|hier|gestern
here|aquí/aqui/acá/aca|aqui/aki/cá|ici|hier
there|allí/ahí/allá/ahi/alli|ali/lá/la/aí|là/la-bas|da/dort/drüben
also|también/tambien|também/tambem|aussi|auch
again|otra vez/de nuevo|de novo|encore|nochmal/wieder
still|todavía/aún/todavia|ainda|encore|noch/immer noch
already|ya|já/ja|déjà/deja|schon/bereits
only|solo/sólo|só/somente/so|seulement/que|nur
just|solo|só|juste|nur/einfach
never|nunca|nunca|jamais|nie/niemals
always|siempre|sempre|toujours|immer
maybe|quizás/quizá/tal vez/capaz|talvez/tlvz|peut-être/peut etre/ptet|vielleicht/vllt
really|de verdad/en serio|sério/serio/mesmo|vraiment/srx|wirklich/echt
sure|claro|claro/certeza|bien sûr|klar/sicher
because|porque/xq|porque/pq|parce que/car/pcq|weil/denn
if|si|se|si|wenn/falls
then|entonces|então/entao|alors|dann
so|así que/entonces|então|donc|also
too|también/demasiado|também/demais|aussi/trop|auch/zu
same|mismo/misma|mesmo/mesma|même|gleich/selbe
other|otro/otra|outro/outra|autre|andere/anderen/anderer
some|algunos/algunas/algo de|alguns/algumas|quelques|einige/paar
something|algo|algo/alguma coisa|quelque chose|etwas/was
nothing|nada|nada|rien|nichts
someone|alguien|alguém/alguem|quelqu'un|jemand
anyone|alguien|alguém/alguem|quelqu'un|jemand
everyone|todos/todo el mundo|todos/galera/pessoal|tout le monde|alle/jeder
nobody|nadie|ninguém/ninguem|personne|niemand/keiner
which|cuál/cual|qual|quel/quelle/lequel|welche/welcher/welches
friend|amigo/amiga|amigo/amiga/mano|ami/amie/pote|freund/freundin/kumpel
friends|amigos/amigas|amigos/amigas|amis/potes|freunde
man|hombre|cara/homem|mec/homme|mann/alter
guys|chicos/gente|galera/pessoal/gente|les gars/gars|leute/jungs
people|gente/personas|gente/pessoas/pessoal|gens/monde|leute
player|jugador|jogador|joueur|spieler
players|jugadores|jogadores|joueurs|spieler
group|grupo/grp|grupo/grp|groupe/grp|gruppe/grp
guild|hermandad/guild/clan|guilda/guild|guilde|gilde
dungeon|mazmorra/instancia|masmorra/dungeon/instância/dg|donjon/instance|dungeon/instanz/ini
dungeons|mazmorras|masmorras|donjons|dungeons/instanzen
raid|banda|raide/raid|raid|schlachtzug/raid
quest|misión/mision|missão/missao/quest|quête/quete|quest/aufgabe
quests|misiones|missões/quests|quêtes|quests
boss|jefe|chefe/boss|boss|boss/endboss
gold|oro|ouro/gold|or/po|gold
silver|plata|prata|argent/pa|silber
price|precio|preço/preco|prix|preis
item|objeto|item|objet|gegenstand/item
items|objetos|itens|objets|gegenstände/items
weapon|arma|arma|arme|waffe
sword|espada|espada|épée/epee|schwert
armor|armadura|armadura|armure|rüstung
mount|montura|montaria|monture|reittier/mount
level|nivel/lvl|nível/nivel/lvl|niveau/lvl/lv|stufe/level/lvl
bag|bolsa|bolsa/bag|sac|tasche
bags|bolsas|bolsas|sacs|taschen
water|agua|água/agua|eau|wasser
food|comida|comida|nourriture/bouffe|essen
help|ayuda|ajuda|aide|hilfe
question|pregunta|pergunta|question|frage
problem|problema|problema|problème/probleme|problem
name|nombre|nome|nom|name
character|personaje|personagem|personnage/perso|charakter/char
class|clase|classe|classe|klasse
warrior|guerrero|guerreiro|guerrier|krieger
mage|mago|mago|mage|magier/mage
priest|sacerdote|sacerdote|prêtre/pretre|priester
rogue|pícaro/picaro|ladino|voleur|schurke
hunter|cazador|caçador/cacador|chasseur|jäger/jaeger
warlock|brujo|bruxo|démoniste/demo|hexenmeister/hexer
druid|druida|druida|druide|druide
paladin|paladín/paladin|paladino|paladin|paladin
shaman|chamán/chaman|xamã/xama|chaman|schamane
healer|sanador/curandero|curador|soigneur|heiler
horde|horda|horda|horde|horde
alliance|alianza|aliança|alliance|allianz
enemy|enemigo|inimigo|ennemi|feind/gegner
world|mundo|mundo|monde|welt
city|ciudad|cidade|ville|stadt
way|camino|caminho|chemin|weg
time|tiempo/vez|tempo/vez|temps/fois|zeit/mal
day|día/dia|dia|jour|tag
night|noche|noite|nuit|nacht
minute|minuto|minuto|minute|minute
minutes|minutos|minutos|minutes|minuten
hour|hora|hora|heure|stunde
hours|horas|horas|heures|stunden
first|primero/primera/primer|primeiro/primeira|premier/première|erste/erster/erstes
last|último/última/ultimo|último/última/ultimo|dernier/dernière|letzte/letzter
next|siguiente/próximo|próximo/proximo|prochain/prochaine|nächste/nächster
big|grande/gran|grande|grand/grande/gros|groß/gross/große
small|pequeño/pequeña/chico|pequeno/pequena|petit/petite|klein/kleine
new|nuevo/nueva|novo/nova|nouveau/nouvelle|neu/neue/neuer
old|viejo/vieja|velho/velha|vieux/vieille|alt/alte
fast|rápido/rapido|rápido/rapido|vite/rapide|schnell
slow|lento/despacio|devagar/lento|lent/lentement|langsam
cheap|barato|barato|pas cher|billig/günstig
broken|roto|quebrado|cassé|kaputt
expensive|caro|caro|cher|teuer
free|gratis|grátis/de graça|gratuit/gratos|kostenlos/gratis/umsonst
ready|listo/listos|pronto/prontos|prêt/prêts/pret|bereit/ready
done|hecho/terminado|feito/pronto|fait/fini|fertig/erledigt
dead|muerto/muerta|morto/morta|mort/morte|tot
alive|vivo|vivo|vivant|lebendig
left|izquierda|esquerda|gauche|links
right|derecha|direita|droite|rechts
up|arriba|cima|haut|oben/hoch
down|abajo|baixo|bas|unten/runter
inside|dentro|dentro|dedans|drin/drinnen
outside|fuera/afuera|fora|dehors|draußen
near|cerca|perto|près|nah/nahe
far|lejos|longe|loin|weit
need|necesitar|precisar|avoir besoin|brauchen
want|querer|querer|vouloir|wollen
have|tener|ter|avoir|haben
go|ir|ir|aller|gehen
come|venir|vir|venir|kommen
can|poder|poder|pouvoir|können
know|saber|saber|savoir|wissen
see|ver|ver|voir|sehen
give|dar|dar|donner|geben
make|hacer|fazer|faire|machen
do|hacer|fazer|faire|machen/tun
buy|comprar|comprar|acheter|kaufen
sell|vender|vender|vendre|verkaufen
pay|pagar|pagar|payer|bezahlen/zahlen
trade|comerciar/intercambiar|trocar/negociar|échanger|handeln/tauschen
invite|invitar|convidar|inviter|einladen
play|jugar|jogar|jouer|spielen
speak|hablar|falar|parler|sprechen
talk|hablar|falar|parler|reden
say|decir|dizer|dire|sagen
understand|entender|entender|comprendre|verstehen
think|creer/pensar|achar/pensar|penser/croire|denken/glauben
like|gustar|gostar|aimer|mögen
love|encantar/amar|amar/adorar|adorer/aimer|lieben
wait|esperar|esperar|attendre|warten
kill|matar|matar|tuer|töten/killen
die|morir|morrer|mourir|sterben
pull|pullear/tirar|puxar|pull/puller|pullen
run|correr|correr|courir|rennen/laufen
stop|parar|parar|arrêter|aufhören/stoppen
follow|seguir|seguir|suivre|folgen
look|mirar|olhar|regarder|schauen
find|encontrar|achar/encontrar|trouver|finden
search|buscar|procurar|chercher|suchen
take|tomar/coger|pegar|prendre|nehmen
get|conseguir/obtener|conseguir/pegar|obtenir/avoir|bekommen/kriegen
use|usar|usar|utiliser|benutzen/nutzen
leave|salir/irse|sair|partir/quitter|gehen/verlassen
start|empezar/comenzar|começar/comecar|commencer|anfangen/starten
finish|terminar/acabar|terminar/acabar|finir/terminer|fertig machen/beenden
heal|curar/sanar|curar|soigner|heilen
repair|reparar|reparar|réparer|reparieren
summon|invocar|invocar/sumonar|invoquer|beschwören
learn|aprender|aprender|apprendre|lernen
fight|luchar/pelear|lutar|combattre|kämpfen
careful|cuidado|cuidado|attention|vorsicht
fun|divertido|divertido|amusant/marrant|lustig
nice|genial/chulo|legal/massa/top|cool/sympa|nett/cool/geil
cool|genial/guay/chido|legal/massa|cool/stylé|cool/geil
sorry|perdón/perdon/lo siento|desculpa/foi mal/desculpe|désolé/desole/dsl/pardon|sorry/sry/entschuldigung/sorri
lol|jaja/jajaja/jeje/xd|kkk/kkkk/kkkkk/rsrs/hahaha|mdr/ptdr/xd|xd/lol
english|inglés/ingles/inglesa|inglês/ingles/inglesa|anglais/anglaise|englisch/englische
spanish|español/espanol/española|espanhol/espanhola|espagnol/espagnole|spanisch/spanische
portuguese|portugués/portugues|português/portugues|portugais|portugiesisch
french|francés/frances/francesa|francês/frances/francesa|français/francais/française/francaise|französisch/französische
german|alemán/aleman/alemana|alemão/alemao/alemã|allemand/allemande|deutsch/deutsche
pet|mascota|pet/mascote|familier|begleiter/haustier
selling|vendo|vendo|je vends/vends|verkaufe
yet|todavía|ainda|encore|noch
buying|compro|compro|j'achète/achète|kaufe
times|veces|vezes|fois|mal
best|mejor|melhor|meilleur|beste
leader|líder|líder|chef/leader|leiter/anführer
reward|recompensa|recompensa|récompense|belohnung
rewards|recompensas|recompensas|récompenses|belohnungen
wife|esposa/mujer|esposa/mulher|femme|frau
husband|esposo/marido|marido|mari|mann
back|de vuelta|de volta|de retour|zurück
great|gran/genial|ótimo/ótima|super/génial|toll/super
bigger|más grande|maior|plus grand|größer
better|mejor|melhor|meilleur|besser
worse|peor|pior|pire|schlechter
stormwind|ventormenta|ventobravo|hurlevent|sturmwind
ironforge|forjaz|altaforja|forgefer|eisenschmiede
undercity|entrañas|cidade baixa|fossoyeuse|unterstadt
silvermoon|lunargenta|luaprata|lune-d'argent|silbermond
orgrimmar|orgrimmar|orgrimmar|orgrimmar|orgrimmar
darnassus|darnassus|darnassus|darnassus|darnassus
fishing|pesca|pesca|pêche|angeln
cooking|cocina|culinária|cuisine|kochkunst
mining|minería|mineração|minage|bergbau
herbalism|herboristería|herborismo|herboristerie|kräuterkunde
skinning|desuello|esfolamento|dépeçage|kürschnerei
tailoring|sastrería|alfaiataria|couture|schneiderei
alchemy|alquimia|alquimia|alchimie|alchemie
blacksmithing|herrería|ferraria|forge|schmiedekunst
engineering|ingeniería|engenharia|ingénierie|ingenieurskunst
enchanting|encantamiento|encantamento|enchantement|verzauberkunst
leatherworking|peletería|couraria|travail du cuir|lederverarbeitung
"""

# Whole phrases (looked for before single words). Same column order as CORE.
PHRASES = r"""
looking for|busco/buscando/buscamos/se busca|procurando/procuro/procuramos|cherche/recherche/on cherche/recherchons|suche/suchen/sucht
looking for group|busco grupo|procurando grupo|cherche groupe|suche gruppe
looking for more|buscamos más|procurando mais|cherche encore|suchen noch
need a tank|necesitamos tanque/falta tanque/falta tank|precisa de tank/falta tank|besoin d'un tank/il manque un tank|brauchen tank/fehlt tank
need a healer|necesitamos healer/falta healer/falta sanador|precisa de healer/falta healer/falta heal|besoin d'un heal/il manque un heal|brauchen heiler/fehlt heiler
need dps|falta dps/necesitamos dps|falta dps/precisa de dps|besoin de dps/il manque des dps|brauchen dps/fehlt dps
i need|necesito|preciso/eu preciso|j'ai besoin/il me faut|ich brauche/brauche
we need|necesitamos/nos falta|precisamos/falta|on a besoin/il nous faut|wir brauchen/brauchen
you need|necesitas|você precisa/vc precisa/precisa|tu as besoin/t'as besoin|du brauchst
do you need|necesitas|você precisa/vc precisa|tu as besoin|brauchst du
i have|tengo|tenho/eu tenho|j'ai|ich habe/ich hab/hab
we have|tenemos|temos|on a/nous avons|wir haben
do you have|tienes|você tem/vc tem|tu as/t'as/vous avez|hast du
i want|quiero|quero/eu quero|je veux|ich will/ich möchte
do you want|quieres|você quer/vc quer|tu veux/vous voulez|willst du/möchtest du
i would like|me gustaría/quisiera|eu gostaria/queria|je voudrais|ich möchte/ich hätte gern
i can|puedo|posso/eu posso|je peux|ich kann
i can't|no puedo|não posso/não consigo|je peux pas/je ne peux pas|ich kann nicht
can you|puedes|você pode/vc pode/pode|tu peux/vous pouvez/peux-tu|kannst du/können sie
can i|puedo|posso|je peux/puis-je|kann ich
i am|soy/estoy|sou/estou/tô/to|je suis/chui|ich bin/bin
i'm|soy/estoy|sou/estou/tô|je suis|ich bin
i'm not|no soy/no estoy|não sou/não estou/não tô|je suis pas/je ne suis pas|ich bin nicht
you are|eres/estás|você é/você está/vc é/vc ta|tu es/t'es/vous êtes|du bist
are you|eres/estás|você é/você está/vc é/vc ta/tá|tu es/t'es/es-tu|bist du
we are|somos/estamos|somos/estamos|on est/nous sommes|wir sind
it is|es/está|é/está/tá|c'est|es ist
it's|es/está|é/tá|c'est|es ist/ist
it's not|no es|não é|c'est pas/ce n'est pas|es ist nicht/ist nicht
there is|hay|tem/há|il y a/y'a|es gibt/gibt es
there are|hay|tem/há|il y a|es gibt
is there|hay|tem|il y a|gibt es
i know|lo sé/ya sé/sé|eu sei/já sei|je sais|ich weiß/weiß ich
i don't know|no sé/ni idea|não sei/sei lá|je sais pas/je ne sais pas/jsp|ich weiß nicht/weiß nicht/keine ahnung
do you know|sabes|você sabe/vc sabe/sabe|tu sais/vous savez|weißt du
i understand|entiendo|entendo/entendi|je comprends/compris|ich verstehe/verstanden
i don't understand|no entiendo|não entendo/não entendi|je comprends pas/je ne comprends pas|ich verstehe nicht/versteh ich nicht
do you speak english|hablas inglés/habla inglés|você fala inglês/fala inglês|tu parles anglais/vous parlez anglais|sprichst du englisch
i speak a little|hablo un poco|falo um pouco|je parle un peu|ich spreche ein bisschen
i don't speak|no hablo|não falo|je parle pas/je ne parle pas|ich spreche kein
i'm going to|voy a|vou|je vais|ich werde
i'm coming|ya voy/voy/voy para allá|tô indo/já vou/to indo|j'arrive|ich komme/komme
on my way|en camino/voy en camino|a caminho/indo|en route/j'arrive|unterwegs/bin unterwegs
let's go|vamos/vámonos/vamonos/dale|vamos/bora/partiu/vamo|allons-y/on y va/go|los geht's/los/auf geht's
let's do|hagamos|vamos fazer/bora fazer|faisons/on fait|lass uns machen
how are you|cómo estás/qué tal/que tal/como estas|como você está/tudo bem/td bem/tudo bom/blz|comment ça va/ça va/ca va|wie geht's/wie gehts/wie geht es dir
i'm fine|estoy bien/todo bien|tô bem/estou bem/tudo certo|ça va/je vais bien|mir geht's gut/mir gehts gut
good luck|buena suerte/suerte|boa sorte|bonne chance|viel glück/viel erfolg
have fun|que te diviertas/diviértete|divirta-se/se diverte|amuse-toi bien|viel spaß
good game|buen juego|bom jogo|bonne partie|gutes spiel
well played|bien jugado|bem jogado|bien joué/bj|gut gespielt/gg wp
good job|buen trabajo/bien hecho|bom trabalho/mandou bem|bon travail/bien joué|gute arbeit/gut gemacht
thank you|gracias|obrigado/obrigada|merci|danke
thank you very much|muchas gracias/mil gracias|muito obrigado/muito obrigada/vlw mesmo|merci beaucoup|vielen dank/danke schön/danke sehr
thanks for the group|gracias por el grupo|obrigado pelo grupo|merci pour le groupe/merci pour le grp|danke für die gruppe
thanks for the invite|gracias por la invitación/gracias por el inv|obrigado pelo convite|merci pour l'invit|danke für die einladung/danke fürs inv
you're welcome|de nada|de nada/por nada|de rien/je t'en prie|bitte/gern geschehen/gerne
no problem|no hay problema/sin problema|sem problema/de boa|pas de problème/pas de souci/pas de soucis|kein problem/kein ding
no worries|tranquilo/no pasa nada|relaxa/de boa/suave|t'inquiète/t'inquiete/pas grave|keine sorge/passt schon
it's ok|está bien/no pasa nada|tudo bem/tá tudo bem/ta tudo bem|c'est bon/c'est pas grave|ist okay/passt/alles gut
my bad|mi culpa/culpa mía|foi mal/minha culpa|ma faute/mon erreur|mein fehler/sorry mein fehler
i'm sorry|lo siento/perdona/perdón|desculpa/me desculpa/sinto muito|désolé/je suis désolé/dsl|tut mir leid/sorry
good morning|buenos días/buen día|bom dia|bonjour|guten morgen/morgen
good afternoon|buenas tardes|boa tarde|bon après-midi|guten tag
good evening|buenas noches|boa noite|bonsoir|guten abend/n'abend
good night|buenas noches|boa noite|bonne nuit|gute nacht/n8
see you|nos vemos/hasta luego|até mais/até logo/falou/flw|à plus/a+/à toute|bis dann/bis später/man sieht sich
see you later|hasta luego/nos vemos luego|até mais tarde/até mais|à plus tard/à plus|bis später
see you tomorrow|hasta mañana|até amanhã|à demain|bis morgen
see you soon|hasta pronto|até logo/até breve|à bientôt|bis bald
have a nice day|que tengas un buen día/buen día|tenha um bom dia/bom dia pra você|bonne journée|schönen tag noch
welcome|bienvenido/bienvenida/bienvenidos|bem-vindo/bem-vinda/bem vindo|bienvenue|willkommen
nice to meet you|mucho gusto/encantado|prazer/prazer em conhecer|enchanté/ravi de te rencontrer|freut mich
where are you from|de dónde eres|de onde você é/de onde vc é|tu viens d'où/d'où viens-tu|woher kommst du
i am from|soy de|sou de/eu sou de|je viens de|ich komme aus
one moment|un momento/un segundo/un seg|um momento/um minuto/pera aí/peraí/pera|un moment/une minute/2 sec/deux secondes|einen moment/moment/sekunde/sek
wait for me|espérame/esperadme/esperame|me espera/espera eu|attends-moi/attendez-moi|warte auf mich/wartet auf mich
be right back|ya vuelvo/ahora vuelvo|já volto|je reviens tout de suite/brb|bin gleich zurück/bin gleich wieder da
i have to go|me tengo que ir/tengo que irme|tenho que ir/preciso ir|je dois y aller/je dois partir|ich muss gehen/ich muss los/muss los
i'm ready|estoy listo/listo|tô pronto/estou pronto/pronto|je suis prêt/prêt|ich bin bereit/bereit
are you ready|estás listo/listos|tá pronto/estão prontos/prontos|t'es prêt/vous êtes prêts/prêts|bist du bereit/seid ihr bereit/bereit
ready check|ready check|ready check|ready check|ready check
how much|cuánto/cuanto|quanto|combien|wie viel/wieviel
how much is it|cuánto cuesta/cuanto vale/cuánto vale|quanto custa/quanto é/qnto|c'est combien/combien ça coûte|wie viel kostet das/was kostet das
how long|cuánto tiempo/cuánto falta|quanto tempo/quanto falta|combien de temps|wie lange
for sale|en venta/se vende|à venda/vendo|à vendre|zu verkaufen
want to buy|quiero comprar/compro|quero comprar/compro|je veux acheter/j'achète|will kaufen/kaufe
want to sell|quiero vender/vendo|quero vender/vendo|je veux vendre/je vends/vends|will verkaufen/verkaufe
too expensive|muy caro/demasiado caro|muito caro/caro demais|trop cher|zu teuer
where are you|dónde estás/donde estas|onde você está/cadê você/onde vc ta|t'es où/où es-tu/tu es où|wo bist du
where is|dónde está/donde esta|onde fica/onde está/cadê|où est/c'est où|wo ist
what's up|qué pasa/que onda/qué onda|e aí/eae/fala aí|quoi de neuf/wesh|was geht/was geht ab
of course|claro/por supuesto|claro/com certeza|bien sûr/évidemment|natürlich/klar/na klar
go ahead|adelante/dale|vai em frente/pode ir/manda ver|vas-y/allez-y|mach ruhig/los
help me|ayúdame/ayudame|me ajuda/me ajude|aide-moi|hilf mir
can you help me|me puedes ayudar/puedes ayudarme/me ayudas|pode me ajudar/me ajuda|tu peux m'aider/vous pouvez m'aider|kannst du mir helfen
can you invite me|me invitas/puedes invitarme|me convida/pode me convidar|tu peux m'inviter/tu m'invites|kannst du mich einladen/lädst du mich ein
invite me|invítame/invitame|me convida/me chama|invite-moi/invite moi|lad mich ein
inv please|inv por favor/inv porfa|inv por favor/inv pf|inv stp/inv svp|inv bitte/inv pls
summon please|sum por favor/invocación por favor|sum por favor|sum stp|summon bitte
one more|uno más/uno mas|mais um|encore un/un de plus|noch einer/einer noch
i'm the tank|soy el tanque/soy tank|sou o tank/sou tank|je suis le tank/je tank|ich bin der tank/ich tanke
i'm the healer|soy el healer/soy healer|sou o healer/sou healer|je suis le heal/je heal|ich bin der heiler/ich heile
i can heal|puedo curar/puedo healear|posso curar/posso healar|je peux heal/je peux soigner|ich kann heilen
i can tank|puedo tanquear|posso tankar|je peux tank|ich kann tanken
need more people|necesitamos más gente/faltan más|precisamos de mais gente/falta gente|il manque du monde|brauchen noch leute/fehlen noch leute
does anyone have|alguien tiene|alguém tem|quelqu'un a|hat jemand
anyone want to|alguien quiere|alguém quer|quelqu'un veut|will jemand
follow me|sígueme/sigueme|me segue/me siga|suis-moi/suivez-moi|folge mir/folgt mir
i'm lost|estoy perdido|tô perdido/estou perdido|je suis perdu|ich habe mich verlaufen
be careful|ten cuidado/cuidado|cuidado/toma cuidado|fais attention/attention|pass auf/vorsicht
don't pull|no pulles/no tires|não puxa/não pulla|ne pull pas/pull pas|pull nicht/nicht pullen
wait for mana|esperad maná/espera maná|espera mana|attendez mana/attends mana|wartet auf mana/warte auf mana
i'm out of mana|no tengo maná/sin maná|tô sem mana/sem mana|plus de mana/j'ai plus de mana|kein mana/hab kein mana mehr
i agree|de acuerdo/estoy de acuerdo|concordo|d'accord/je suis d'accord|einverstanden/stimmt
you're right|tienes razón|você tem razão/tem razão|t'as raison/tu as raison|du hast recht/stimmt
what do you need|qué necesitas|do que você precisa/o que você precisa|de quoi tu as besoin|was brauchst du
what level|qué nivel|qual nível/que nível|quel niveau|welches level/welche stufe
what class|qué clase|qual classe|quelle classe|welche klasse
which dungeon|qué mazmorra|qual dungeon/qual masmorra|quel donjon|welcher dungeon/welche ini
what is this|qué es esto|o que é isso|c'est quoi ça/qu'est-ce que c'est|was ist das
what time|a qué hora|que horas/a que horas|à quelle heure|um wie viel uhr/wann
right now|ahora mismo|agora mesmo|tout de suite|jetzt sofort/sofort
in a minute|en un minuto|em um minuto|dans une minute|gleich/in einer minute
a little|un poco|um pouco/um pouquinho|un peu|ein bisschen/etwas
a lot|mucho|muito|beaucoup|viel
very good|muy bien/muy bueno|muito bom/muito bem|très bien/très bon|sehr gut
very nice|muy bonito/muy chulo|muito legal|très cool/trop bien|sehr schön
not bad|no está mal|nada mal/nada mau|pas mal|nicht schlecht
let me know|avísame|me avisa|dis-moi/préviens-moi|sag bescheid
does anyone know|alguien sabe|alguém sabe|quelqu'un sait|weiß jemand
can someone|alguien puede|alguém pode|quelqu'un peut|kann jemand
can anyone|alguien puede|alguém pode|quelqu'un peut|kann jemand
can someone help me|alguien me puede ayudar/alguien me ayuda|alguém pode me ajudar/alguém me ajuda|quelqu'un peut m'aider|kann mir jemand helfen
can you help me with|me puedes ayudar con|pode me ajudar com|tu peux m'aider pour/tu peux m'aider avec|kannst du mir helfen bei
can help me|me puede ayudar|pode me ajudar|peut m'aider|kann mir helfen
help me with|ayúdame con|me ajuda com|aide-moi avec|hilf mir bei
i can't find it|no lo encuentro|não acho/não encontro|je le trouve pas/je ne le trouve pas|ich finde es nicht
i can't find|no encuentro|não acho/não encontro|je trouve pas|ich finde nicht/ich finde kein
where can i find|dónde encuentro|onde eu acho/onde encontro|où je trouve/où trouver|wo finde ich
if interested|si te interesa|se tiver interesse|si intéressé|bei interesse
how much is|cuánto cuesta/cuanto cuesta|quanto custa|combien coûte/combien coute|wie viel kostet/was kostet
can you invite me|me puedes invitar|me convida|tu peux m'inviter|kannst du mich einladen
i'm looking for|busco/estoy buscando|tô procurando/estou procurando/procuro|je cherche|ich suche
we're looking for|buscamos/estamos buscando|estamos procurando/procuramos|on cherche/nous cherchons|wir suchen
i need help|necesito ayuda|preciso de ajuda|j'ai besoin d'aide|ich brauche hilfe
need help|necesito ayuda|preciso de ajuda|besoin d'aide|brauche hilfe
how bad|qué mal/que mal|que ruim/que pena|dommage/c'est nul|wie schlecht/schade
it's fine|está bien/esta bien|tá bom/ta bom/tá bem|c'est bon/ça va|passt/ist gut
i'm going to do|voy a hacer|vou fazer|je vais faire|ich mache
who's coming|quién viene|quem vem|qui vient|wer kommt
i don't want|no quiero|não quero|je veux pas/je ne veux pas|ich will nicht
i don't have|no tengo|não tenho|j'ai pas/je n'ai pas|ich habe kein/ich habe nicht
i don't need|no necesito|não preciso|j'ai pas besoin|ich brauche nicht/ich brauche kein
do you want to|quieres|quer/você quer|tu veux|willst du
i'm dead|estoy muerto|tô morto/morri|je suis mort|ich bin tot
"""

# Conjugated verbs and other forms (foreign -> english). Read only (foreign to English).
FORMS = {
"es": r"""
esperar=wait; espero=I'm waiting; esperando=waiting; espera=wait
llamar=call; llama=calls; llamando=calling; llamo=I call; conmigo=with me; contigo=with you; dime=tell me; dame=give me; ayúdame=help me; avísame=let me know; último=last; última=last; últimos=last; mi=my; mis=my; si=if; matar=kill; conseguir=get
soy=I am; eres=you are; es=is; somos=we are; son=are; sois=you are
estoy=I am; estás=you are; está=is; estamos=we are; están=are; estan=are
tengo=I have; tienes=you have; tiene=has; tenemos=we have; tienen=have; tenéis=you have
voy=I'm going; vas=you go; va=goes; vamos=let's go; van=go; vais=you go
puedo=I can; puedes=you can; puede=can; podemos=we can; pueden=can; podéis=you can
quiero=I want; quieres=you want; quiere=wants; queremos=we want; quieren=want
necesito=I need; necesitas=you need; necesita=needs; necesitamos=we need; necesitan=need
sé=I know; sabes=you know; sabe=knows; sabemos=we know; saben=know
hago=I do; haces=you do; hace=does; hacemos=we do; hacen=do
vengo=I'm coming; vienes=you come; viene=comes; venimos=we come; vienen=come; ven=come; venid=come
hay=there is; he=I have; has=you have; ha=has; hemos=we have; han=have
doy=I give; das=you give; da=gives; damos=we give; dan=give
veo=I see; ves=you see; ve=sees; vemos=we see
digo=I say; dices=you say; dice=says; dijo=said
juego=I play; juegas=you play; juega=plays; jugamos=we play
vendo=selling; compro=buying; busco=looking for; buscamos=we are looking for; buscando=looking for
falta=missing; faltan=missing; entiendo=I understand; entiendes=you understand
hablo=I speak; hablas=you speak; habla=speaks; gusta=likes; gustan=like; encanta=love
era=was; fue=was; estaba=was; tenía=had; tenia=had; fui=I went
sería=would be; podría=could; podrías=could you; debo=I must; debes=you must; hay que=you have to
tengo que=I have to; tienes que=you have to; tenemos que=we have to; voy a=I'm going to; vamos a=let's
nos=us; te=you; le=him; les=them; mató=killed; mataron=killed; murió=died; morí=I died; morimos=we died; hecho=done; muerto=dead; perdido=lost; listo=ready; listos=ready
oye=hey; pides=you ask; pido=I ask; encuentro=I find; encuentras=you find; busca=looks for; del=of the; xq=why; pq=why; tb=also; tmb=also; q=what; k=what; d=of; x=for; bn=good; msj=message
""",
"pt": r"""
espera=wait; esperando=waiting; esperar=wait
comigo=with me; contigo=with you; último=last; última=last; chamando=calling; chama=calls; chamar=call; matar=kill; pegar=get
sou=I am; é=is; e=and; somos=we are; são=are; sao=are
estou=I am; tô=I'm; to=I'm; está=is; tá=is; ta=is; estamos=we are; tamo=we are; estão=are; tão=are
tenho=I have; tem=has; temos=we have; têm=have
vou=I'm going; vai=go; vamos=let's go; vamo=let's go; vão=go
posso=I can; pode=can; podemos=we can; podem=can; consigo=I can; consegue=can
quero=I want; quer=wants; queremos=we want; querem=want
preciso=I need; precisa=needs; precisamos=we need; precisam=need
sei=I know; sabe=knows; sabemos=we know; sabem=know
faço=I do; faco=I do; faz=does; fazemos=we do; fazem=do
venho=I'm coming; vem=come; vêm=come
dou=I give; dá=gives; da=of the; damos=we give
vejo=I see; vê=sees; ve=see
digo=I say; diz=says; disse=said
jogo=I play; joga=plays; jogamos=we play; jogando=playing
vendo=selling; compro=buying; procuro=looking for; procurando=looking for; procuramos=we are looking for
falta=missing; faltam=missing; entendo=I understand; entendi=I understood; entende=understands
falo=I speak; fala=speaks; gosto=I like; gosta=likes; curto=I like
era=was; foi=was; estava=was; tava=was; tinha=had; fui=I went
seria=would be; poderia=could; devo=I must; deve=must; tenho que=I have to; tem que=have to; vou ter que=I will have to
fica=is; ficar=stay; cadê=where is; cade=where is; bora=let's go; partiu=let's go; vlw=thanks; flw=bye; blz=ok; tmj=we're together
morri=I died; morreu=died; matou=killed; morto=dead; perdido=lost; pronto=ready; prontos=ready; feito=done
vc=you; vcs=you all; voce=you; vocês=you all; voces=you all; pq=why; tb=also; tbm=also; q=what; mt=very; mto=very; td=all; hj=today; agr=now; msm=same; n=not; ñ=not; s=yes; tmb=also; cmg=with me; ctg=with you; pra=for; pro=for the; numa=in a; num=in a; dum=of a; duma=of a
""",
"fr": r"""
attends=wait; attendre=wait; attend=waits
dernier=last; dernière=last; appelle=calls; appeler=call
suis=am; es=are; est=is; sommes=are; êtes=are; etes=are; sont=are
ai=have; as=have; a=has; avons=have; avez=have; ont=have
vais=am going; vas=are going; va=goes; allons=let's go; allez=go; vont=go
peux=can; peut=can; pouvons=can; pouvez=can; peuvent=can
veux=want; veut=wants; voulons=want; voulez=want; veulent=want; voudrais=would like
sais=know; sait=knows; savons=know; savez=know
fais=do; fait=does; faisons=do; faites=do; font=do
viens=come; vient=comes; venons=come; venez=come; viennent=come
dois=must; doit=must; devons=must; devez=must; faut=need to; il faut=we need
vois=see; voit=sees; voyez=see
dis=say; dit=says; dites=say
joue=play; joues=play; jouons=play; jouez=play
cherche=looking for; cherchons=looking for; cherchez=looking for; recherche=looking for
vends=selling; vend=sells; achète=buying; achete=buying; achat=buying
manque=missing; manquent=missing; comprends=understand; comprend=understands
parle=speak; parles=speak; parlez=speak; aime=like; aimes=like
était=was; etait=was; étais=was; avait=had; avais=had
c'est=it's; c=it's; j'ai=I have; je=I; j'suis=I'm; chui=I'm; jsuis=I'm; t'es=you are; t'as=you have; t'inquiète=don't worry
y'a=there is; ya=there is; y a=there is; il y a=there is; n'est=is
mort=dead; perdu=lost; prêt=ready; prets=ready; fini=done
stp=please; svp=please; slt=hi; cc=hi; mdr=lol; ptdr=lol; dsl=sorry; jsp=I don't know; tkt=don't worry; pk=why; pq=why; pcq=because; bcp=a lot; tt=all; ds=in; ms=but; dc=so; tjrs=always; mtn=now; qqn=someone; qq=some; jpp=I can't; rdv=meeting; bjr=hello; bsr=good evening; ajd=today
""",
"de": r"""
warte=wait; wartet=waits; warten=wait
wenn=if
muss=have to; musst=have to; müssen=have to
ruft=calls; rufe=call; rufen=call; keiner=nobody; zurück=back; bekommen=get; letzten=last; letzte=last; letzter=last; getötet=killed
bin=am; bist=are; ist=is; sind=are; seid=are
habe=have; hab=have; hast=have; hat=has; haben=have; habt=have
gehe=go; geh=go; gehst=go; geht=goes; gehen=go
kann=can; kannst=can; können=can; koennen=can; könnt=can
will=want; willst=want; wollen=want; wollt=want; möchte=would like; moechte=would like
brauche=need; brauch=need; brauchst=need; braucht=needs; brauchen=need
weiß=know; weiss=know; weißt=know; weisst=know; wissen=know
mache=do; mach=do; machst=do; macht=does; machen=do
komme=come; komm=come; kommst=come; kommt=comes; kommen=come
gibt=gives; gib=give; gebe=give; geben=give
sehe=see; siehst=see; sieht=sees; sehen=see
sage=say; sagst=say; sagt=says
spiele=play; spielst=play; spielt=plays; spielen=play
suche=looking for; sucht=looking for; suchen=looking for
verkaufe=selling; kaufe=buying; fehlt=missing; fehlen=missing
verstehe=understand; versteh=understand; verstehst=understand; spreche=speak; sprichst=speak; spricht=speaks
war=was; waren=were; wird=will; werde=will; wirst=will; würde=would; wäre=would be
gehts=how is it going; geht's=how is it going; gibts=is there; gibt's=is there; geht's=how is it going
finde=find; findest=find; findet=finds; anschreiben=message me; meld dich=message me; tot=dead; verloren=lost; bereit=ready; fertig=done
bitte=please; danke=thanks; mfg=regards; lg=regards; vllt=maybe; evtl=possibly; ka=no idea; nen=a; ne=a; n=a; nix=nothing; net=not; nö=no; jo=yes; jap=yes; joa=yeah
""",
}

# Never translated, never used to detect a language (WoW / internet shorthand).
PASSTHRU = """lf lfg lfm lf1m lf2m lf3m lf4m wts wtb wtt pst tank tanks heal heals healer healers dps dd mt ot aoe cc gg
wp gl hf brb afk inv rdy rez res buff buffs nerf greed need loot ss hs hp mp xp ilvl gs bis dkp bg bgs arena pvp pve rp
dg dung ony mc bwl zg aq naxx ubrs lbrs brd strat scholo dm sm rfc wc sfk bfd rfk rfd uld zf mara st smgy smarm smcath smlib
ok okay lol lmao omg wtf afaik imo btw np gz grats ty thx pls plz plx tyvm wb kk k xd ^^ :) :( :d ;) <3 hc hm boe bop ah"""

# English shorthand written by the player (normalised before translating out).
EN_SHORT = {
  "u": "you", "r": "are", "ur": "your", "pls": "please", "plz": "please", "thx": "thanks", "ty": "thank you",
  "tyvm": "thank you very much", "np": "no problem", "idk": "i don't know", "im": "i'm", "dont": "don't",
  "cant": "can't", "wont": "won't", "lets": "let's", "whats": "what's", "theres": "there's", "youre": "you're",
  "gonna": "going to", "wanna": "want to", "gotta": "have to", "b": "be", "c": "see", "cya": "see you",
  "brb": "be right back", "gl": "good luck", "hf": "have fun", "wp": "well played", "gj": "good job",
  "sry": "sorry", "srry": "sorry", "ppl": "people", "tho": "though", "rn": "right now", "msg": "message",
  "w/": "with", "w/o": "without", "bc": "because", "cuz": "because", "coz": "because",
}

# English adjectives that sit BEFORE the noun in Spanish/Portuguese/French too (no swap).
PRENOMINAL = "good bad big great small little new old first last next other same many few some all every each own young long short best worst"

# English nouns in the tables above (the X side of these is a noun: "espada rota" -> "broken sword")
NOUNS = """friend friends man guys people player players group guild dungeon dungeons raid quest quests boss gold silver price
item items weapon sword armor mount level bag bags water food help question problem name character class warrior mage priest
rogue hunter warlock druid paladin shaman healer horde alliance enemy world city way time day night minute minutes hour hours
trainer teacher vendor bank mailbox inn innkeeper hearthstone wolf spell talent profession herb ore leather cloth potion key map cave village camp
reward rewards pet pets gear chest tank run fight wife husband skill skills recipe recipes bracers boots gloves helm shield staff bow mace axe dagger"""

# Articles and other words before a noun, chosen by the noun's gender (m, f, n) and number (pm, pf, pn).
DETS_OUT = {
 "es": {"the": "el la - los las", "a": "un una - unos unas", "an": "un una - unos unas", "this": "este esta - estos estas",
        "that": "ese esa - esos esas", "these": "estos estas - estos estas", "those": "esos esas - esos esas",
        "my": "mi mi - mis mis", "your": "tu tu - tus tus", "our": "nuestro nuestra - nuestros nuestras",
        "his": "su su - sus sus", "her": "su su - sus sus", "their": "su su - sus sus", "some": "algún alguna - algunos algunas"},
 "pt": {"the": "o a - os as", "a": "um uma - uns umas", "an": "um uma - uns umas", "this": "este esta - estes estas",
        "that": "esse essa - esses essas", "these": "estes estas - estes estas", "those": "esses essas - esses essas",
        "my": "meu minha - meus minhas", "your": "seu sua - seus suas", "our": "nosso nossa - nossos nossas",
        "his": "seu sua - seus suas", "her": "seu sua - seus suas", "their": "seu sua - seus suas", "some": "algum alguma - alguns algumas"},
 "fr": {"the": "le la - les les", "a": "un une - des des", "an": "un une - des des", "this": "ce cette - ces ces",
        "that": "ce cette - ces ces", "these": "ces ces - ces ces", "those": "ces ces - ces ces",
        "my": "mon ma - mes mes", "your": "ton ta - tes tes", "our": "notre notre - nos nos",
        "his": "son sa - ses ses", "her": "son sa - ses ses", "their": "leur leur - leurs leurs", "some": "quelque quelque - quelques quelques"},
 "de": {"the": "der die das die die die", "a": "ein eine ein - - -", "an": "ein eine ein - - -", "this": "dieser diese dieses diese diese diese",
        "that": "der die das die die die", "these": "diese diese diese diese diese diese", "those": "die die die die die die",
        "my": "mein meine mein meine meine meine", "your": "dein deine dein deine deine deine", "our": "unser unsere unser unsere unsere unsere",
        "his": "sein seine sein seine seine seine", "her": "ihr ihre ihr ihre ihre ihre", "their": "ihr ihre ihr ihre ihre ihre", "some": "etwas etwas etwas einige einige einige"},
}
# order of the 6 slots above: m f n pm pf pn  ("-" = not used)
NOT_PLURAL = "this is was his its yes bus us has does goes gas less boss class glass miss kiss pass cross plus thus always perhaps chess news series species"

# English adjectives Lexicon always treats as adjectives (word order going in and out)
EN_ADJ_EXTRA = """broken cheap expensive new old good bad big small rare epic legendary common green blue purple grey gray
white black red yellow dark light dead alive fast slow strong weak free full empty ready hard easy long short high low heavy
cool nice great beautiful ugly hot cold dangerous safe lost hidden magic magical holy evil secret ancient huge tiny angry happy sad"""

# ---------------------------------------------------------------------------------------------
# r2 (2026-12-08): chat slang and short forms per language (foreign -> english), from research
# (Spanish/Portuguese/French/German texting and gaming slang lists) - read like FORMS.
SLANG = {
"es": r"""
q=what; k=what; ke=what; qe=what; xq=because; xk=because; pq=because; pk=because; porq=because; x=for; xa=for; pa=for; pa'=for
tb=also; tmb=also; tmbn=also; tbn=also; bn=well; bno=good; bueno=good; weno=good; ntp=don't worry; npn=no problem; ntc=no way
xfa=please; porfa=please; porfi=please; plis=please; pls=please; grax=thanks; grs=thanks; grcs=thanks; graciass=thanks
d=of; dl=of the; nd=nothing; td=all; tds=everyone; msj=message; md=DM; pti=FYI; cdt=take care; salu2=cheers; bss=kisses
ola=hello; holi=hi; wenas=hi; buenas=hi; ta=is; tan=are; toy=I'm; toi=I'm; tamos=we are; dnd=where; cn=with; sq=it's just that
q tal=how's it going; q onda=what's up; qué onda=what's up; que pasa=what's up; q pasa=what's up; todo bien=all good
wey=dude; güey=dude; guey=dude; bro=bro; tio=dude; tío=dude; che=hey; pana=buddy; parce=buddy; chamo=dude; compa=buddy
crack=pro; manco=noob; malo=bad; pro=pro; noob=noob; nub=noob; lag=lag; jaja=haha; jajaja=hahaha; jeje=hehe; jsjs=haha; xd=xD
pj=character; pjs=characters; nv=level; lvl=level; subir=level up; subiendo=leveling; subo=I level up; farmear=farm; farmeando=farming
lootear=loot; pullear=pull; pulleo=I pull; tankear=tank; tanqueo=I tank; healear=heal; healeo=I heal; curo=I heal; cura=heals
rez=rez; resu=rez; revivir=revive; revive=revive; mazmo=dungeon; mazmos=dungeons; insta=instance; instancia=instance; ins=instance
herma=guild; hermandad=guild; invi=invite; invitame=invite me; invítame=invite me; susu=whisper; susurro=whisper; susurrame=whisper me
mp=whisper; privado=whisper; dame=give me; pasame=give me; pásame=give me; pásamelo=give it to me; ahi=there; ahí=there; aca=here
ya=already; ya voy=I'm coming; vamo=let's go; dale=go ahead; listo=ready; listos=ready; afk=afk; brb=brb; vuelvo=I'll be back
gg=gg; wp=wp; ez=easy; f=F; nada=nothing; obvio=obviously; claro=sure; seguro=sure; igual=anyway; osea=I mean; o sea=I mean
""",
"pt": r"""
vlw=thanks; valeu=thanks; obg=thanks; brigado=thanks; brigada=thanks; flw=bye; falou=bye; fui=I'm off; tmj=got your back
pdp=deal; blz=okay; beleza=okay; sdd=miss you; d+=awesome; rs=lol; rsrs=lol; kkk=haha; kkkk=haha; kkkkk=hahaha; hahaha=hahaha
mds=OMG; mdss=OMG; slk=I don't know; sla=I don't know; sei la=I don't know; sei lá=I don't know; slc=you know; tlg=you know; ta ligado=you know
oq=what; o q=what; qnd=when; qm=who; cmg=with me; ctg=with you; vc=you; vcs=you all; voce=you; cê=you; ce=you; oce=you
tb=also; tbm=also; tbem=also; nd=nothing; td=all; hj=today; amn=tomorrow; agr=now; msg=message; pfv=please; pf=please; pfvr=please
n=not; ñ=not; nao=not; s=yes; ss=yes; sim=yes; mt=very; mto=very; mts=many; msm=same; tava=was; tá=is; ta=is; tô=I'm; to=I'm
pra=for; pro=for the; pros=for the; num=not; eh=is; é=is; aki=here; ai=there; aí=there; la=there; lá=there
upar=level up; upando=leveling; upei=I leveled up; upo=I level up; farmar=farm; farmando=farming; dropar=drop; dropou=dropped
lootar=loot; lotar=loot; pullar=pull; tankar=tank; tanko=I tank; healar=heal; healo=I heal; curo=I heal; reviver=revive; ressar=rez
pt=party; grupo=group; dg=dungeon; dgs=dungeons; dunga=dungeon; masmorra=dungeon; raide=raid; x1=1v1; pv=whisper; privado=whisper
manda inv=send invite; me chama=whisper me; me chama pv=whisper me; da inv=invite; dá inv=invite; dar inv=invite; inv pf=invite please
galera=everyone; pessoal=everyone; mano=bro; mana=sis; vei=dude; véi=dude; parça=buddy; brother=bro; suave=cool; de boa=all good
bora=let's go; partiu=let's go; cadê=where is; cade=where is; ta osso=it's tough; top=great; massa=awesome; show=great; firmeza=cool
noob=noob; nub=noob; ruim=bad; gg=gg; ez=easy; afk=afk; brb=brb; ja volto=be right back; já volto=be right back
""",
"fr": r"""
mdr=lol; ptdr=lol; xptdr=lol; lol=lol; jsp=I don't know; chais pas=I don't know; jsais pas=I don't know; tkt=don't worry
osef=who cares; dsl=sorry; stp=please; svp=please; slt=hi; cc=hi; coucou=hi; kikou=hi; bjr=hello; bsr=good evening; wsh=hey; wesh=hey
re=hi again; a+=see ya; ++=see ya; a12c4=see you around; bcp=a lot; pk=why; pq=why; pcq=because; pck=because; psk=because; pr=for
ajd=today; auj=today; dem1=tomorrow; tt=all; ts=all; tjrs=always; tjs=always; mtn=now; qqn=someone; qqch=something; qd=when
jpp=I can't take it; cv=it's fine; ca va=it's fine; ça va=it's fine; g=I have; c=it's; ct=it was; t=you are; jtm=love you
keske=what; koi=what; kwa=what; pkoi=why; vrmt=really; vrm=really; oklm=chill; frr=bro; frère=bro; ez=easy; bj=well played
donj=dungeon; donjs=dungeons; inst=instance; insta=instance; pex=level up; pexer=level up; up=level up; je up=I level up
farm=farm; farmer=farm; drop=drop; dropé=dropped; loot=loot; looter=loot; heal=heal; heals=heals; soigneur=healer; heal moi=heal me
rez=rez; res=rez; rez moi=rez me; mp=whisper; mp moi=whisper me; chuchote=whisper; invit=invite; invite moi=invite me; grp=group
ui=yes; ouai=yeah; ouais=yeah; nn=no; non=no; vazy=go ahead; vas-y=go ahead; dac=ok; d'acc=ok; mrc=thanks; mci=thanks; rdv=meeting
jsuis=I'm; jvais=I'm going; jpeux=I can; jveux=I want; jcrois=I think; jsais=I know; ou c'est=where it is; c ou=where is it; c'est ou=where is it; chui=I'm; y a=there is; ya=there is; y'a=there is
""",
"de": r"""
kp=no idea; ka=no idea; kA=no idea; keine ahnung=no idea; kein plan=no idea; vllt=maybe; vlt=maybe; iwie=somehow; iwo=somewhere
bzw=or rather; zb=for example; usw=etc; mfg=regards; lg=regards; hdl=love you; nix=nothing; nö=no; ne=no; nee=no
jo=yes; joa=yeah; jup=yep; jap=yep; jop=yep; jaa=yes; moin=hi; servus=hi; hi=hi; hallöchen=hi; tach=hi; nabend=good evening
bb=bye; cu=see you; ciao=bye; tschö=bye; gn8=good night; n8=good night; gute n8=good night; gz=congrats; grats=congrats; gratz=congrats
wb=welcome back; re=back; sry=sorry; sorri=sorry; dankö=thanks; dange=thanks; thx=thanks; bt=please; pls=please; plz=please
ini=dungeon; inis=dungeons; instanz=dungeon; rnd=random; random=random; grp=group; gruppe=group; ts=TeamSpeak; dc=Discord
heiler=healer; heal=heal; heilen=heal; dd=dps; pullen=pull; pull=pull; looten=loot; farmen=farm; leveln=level up; lvln=level up
hochleveln=level up; skillen=skill; buffen=buff; rezzen=rez; ressen=rez; wipen=wipe; whispern=whisper; anwhispern=whisper; flüstern=whisper
nen=a; nem=a; ner=a; hab=have; haste=do you have; kannste=can you; biste=are you; willste=do you want; machste=are you doing
weißte=you know; weisste=you know; isses=is it; gibts=is there; kommste=are you coming; brauchste=do you need; gehste=are you going
lust=up for; lust auf=up for; bock=up for; bock auf=up for; hast du lust=do you want to; alles klar=all good; passt=fine; läuft=going well; geil=awesome; krass=crazy; digga=dude; diggi=dude; alter=dude; bro=bro; ich bin raus=I'm out
""",
}

# Dungeon / raid names in each language -> English (understood coming in; going out the English name stays).
DUNGEONS = r"""
deadmines|minas de la muerte/las minas de la muerte|minas mortas|mortemines/les mortemines|todesminen/die todesminen
wailing caverns|cuevas de los lamentos/cavernas de los lamentos|caverna ululante/cavernas ululantes|cavernes des lamentations|höhlen des wehklagens
ragefire chasm|sima ígnea/sima ignea|cavernas ígneas/abismo ígneo|gouffre de ragefeu|flammenschlund
shadowfang keep|castillo de colmillo oscuro|bastilha presa negra/castelo presa negra|donjon d'ombrecroc|burg schattenfang
blackfathom deeps|cavernas de brazanegra|profundezas negras|profondeurs de brassenoire|tiefschwarze grotte
the stockade|las mazmorras|o cárcere/cárcere|la prison|das verlies
scarlet monastery|monasterio escarlata|monastério escarlate|monastère écarlate|scharlachrote kloster/scharlachrotes kloster/kloster
razorfen kraul|horado rajacieno|urzal dos tuscos|kraal de tranchebauge|kral der klingenhauer
razorfen downs|zahúrda rajacieno|urzal dos mortos|souilles de tranchebauge|hügel der klingenhauer
blackrock depths|profundidades de roca negra|abismo rocha negra|profondeurs de rochenoire/profondeurs de blackrock|schwarzfelstiefen
blackrock spire|cumbre de roca negra|pico rocha negra|pic rochenoire|schwarzfelsspitze
dire maul|la masacre|gládio cruel|hache-tripes|düsterbruch
molten core|núcleo de magma|núcleo derretido|cœur du magma/coeur du magma|geschmolzener kern
blackwing lair|guarida alanegra|covil asa negra|repaire de l'aile noire|pechschwingenhort
onyxia's lair|guarida de onyxia|covil da onyxia|repaire d'onyxia|onyxias hort
"""

# Verb tables for writing OUT (infinitive -> I, you, he/she/it, we, you all, they). Regular verbs follow the
# endings in Engine.lua; these are the irregular ones players use most.
CONJ = {
"es": """ser:soy eres es somos sois son; estar:estoy estás está estamos estáis están; tener:tengo tienes tiene tenemos tenéis tienen
ir:voy vas va vamos vais van; hacer:hago haces hace hacemos hacéis hacen; poder:puedo puedes puede podemos podéis pueden
querer:quiero quieres quiere queremos queréis quieren; saber:sé sabes sabe sabemos sabéis saben; venir:vengo vienes viene venimos venís vienen
decir:digo dices dice decimos decís dicen; dar:doy das da damos dais dan; ver:veo ves ve vemos veis ven; jugar:juego juegas juega jugamos jugáis juegan
encontrar:encuentro encuentras encuentra encontramos encontráis encuentran; pensar:pienso piensas piensa pensamos pensáis piensan
entender:entiendo entiendes entiende entendemos entendéis entienden; volver:vuelvo vuelves vuelve volvemos volvéis vuelven
seguir:sigo sigues sigue seguimos seguís siguen; pedir:pido pides pide pedimos pedís piden; salir:salgo sales sale salimos salís salen
conocer:conozco conoces conoce conocemos conocéis conocen; morir:muero mueres muere morimos morís mueren; dormir:duermo duermes duerme dormimos dormís duermen
empezar:empiezo empiezas empieza empezamos empezáis empiezan; poner:pongo pones pone ponemos ponéis ponen; traer:traigo traes trae traemos traéis traen
oír:oigo oyes oye oímos oís oyen; costar:cuesta cuestas cuesta costamos costáis cuestan; preferir:prefiero prefieres prefiere preferimos preferís prefieren
""",
"pt": """ser:sou é é somos são são; estar:estou está está estamos estão estão; ter:tenho tem tem temos têm têm; ir:vou vai vai vamos vão vão
fazer:faço faz faz fazemos fazem fazem; poder:posso pode pode podemos podem podem; querer:quero quer quer queremos querem querem
saber:sei sabe sabe sabemos sabem sabem; vir:venho vem vem vimos vêm vêm; dizer:digo diz diz dizemos dizem dizem; dar:dou dá dá damos dão dão
ver:vejo vê vê vemos veem veem; conseguir:consigo consegue consegue conseguimos conseguem conseguem; pedir:peço pede pede pedimos pedem pedem
sair:saio sai sai saímos saem saem; dormir:durmo dorme dorme dormimos dormem dormem; perder:perco perde perde perdemos perdem perdem
trazer:trago traz traz trazemos trazem trazem; ouvir:ouço ouve ouve ouvimos ouvem ouvem; morrer:morro morre morre morremos morrem morrem
""",
"fr": """appeler:appelle appelles appelle appelons appelez appellent; jeter:jette jettes jette jetons jetez jettent; être:suis es est sommes êtes sont; avoir:ai as a avons avez ont; aller:vais vas va allons allez vont; faire:fais fais fait faisons faites font
pouvoir:peux peux peut pouvons pouvez peuvent; vouloir:veux veux veut voulons voulez veulent; savoir:sais sais sait savons savez savent
venir:viens viens vient venons venez viennent; dire:dis dis dit disons dites disent; voir:vois vois voit voyons voyez voient
prendre:prends prends prend prenons prenez prennent; comprendre:comprends comprends comprend comprenons comprenez comprennent
mettre:mets mets met mettons mettez mettent; devoir:dois dois doit devons devez doivent; partir:pars pars part partons partez partent
sortir:sors sors sort sortons sortez sortent; tenir:tiens tiens tient tenons tenez tiennent; connaître:connais connais connaît connaissons connaissez connaissent
croire:crois crois croit croyons croyez croient; mourir:meurs meurs meurt mourons mourez meurent; dormir:dors dors dort dormons dormez dorment
manger:mange manges mange mangeons mangez mangent; acheter:achète achètes achète achetons achetez achètent; payer:paie paies paie payons payez paient
""",
"de": """sein:bin bist ist sind seid sind; haben:habe hast hat haben habt haben; werden:werde wirst wird werden werdet werden
können:kann kannst kann können könnt können; wollen:will willst will wollen wollt wollen; müssen:muss musst muss müssen müsst müssen
mögen:mag magst mag mögen mögt mögen; wissen:weiß weißt weiß wissen wisst wissen; geben:gebe gibst gibt geben gebt geben
sehen:sehe siehst sieht sehen seht sehen; nehmen:nehme nimmst nimmt nehmen nehmt nehmen; sprechen:spreche sprichst spricht sprechen sprecht sprechen
helfen:helfe hilfst hilft helfen helft helfen; essen:esse isst isst essen esst essen; fahren:fahre fährst fährt fahren fahrt fahren
laufen:laufe läufst läuft laufen lauft laufen; lesen:lese liest liest lesen lest lesen; treffen:treffe triffst trifft treffen trefft treffen
vergessen:vergesse vergisst vergisst vergessen vergesst vergessen; finden:finde findest findet finden findet finden; warten:warte wartest wartet warten wartet warten
""",
}

# More English shorthand (written by the player, expanded before translating out)
EN_SHORT_MORE = {
  "omw": "on my way", "nvm": "never mind", "imo": "in my opinion", "btw": "by the way", "tbh": "to be honest",
  "lemme": "let me", "gimme": "give me", "kinda": "kind of", "dunno": "i don't know", "ya": "you", "yea": "yes",
  "yeah": "yes", "yep": "yes", "yup": "yes", "nah": "no", "nope": "no", "k": "ok", "kk": "ok", "gz": "congrats",
  "grats": "congrats", "b4": "before", "l8r": "later", "sec": "second", "min": "minute", "mins": "minutes",
  "wb": "welcome back", "ty4": "thanks for", "thnx": "thanks", "thanx": "thanks", "pl0x": "please",
  "smth": "something", "sth": "something", "sb": "somebody", "every1": "everyone", "any1": "anyone", "some1": "someone",
  "ill": "i'll", "youll": "you'll", "id": "i'd", "ive": "i've", "doesnt": "doesn't", "didnt": "didn't", "isnt": "isn't",
  "arent": "aren't", "wasnt": "wasn't", "havent": "haven't", "hasnt": "hasn't", "couldnt": "couldn't", "wouldnt": "wouldn't",
  "shouldnt": "shouldn't", "thats": "that's", "wheres": "where's", "hows": "how's", "whos": "who's", "theyre": "they're",
}

# More chat phrases (r2) - same columns as PHRASES
PHRASES_MORE = r"""
linen cloth|paño de lino|tecido de linho|étoffe de lin|leinenstoff
wool cloth|paño de lana|tecido de lã|étoffe de laine|wollstoff
silk cloth|paño de seda|tecido de seda|étoffe de soie|seidenstoff
mageweave cloth|paño de tejido mágico|tecido mágico|tisse-mage|magiestoff
runecloth|paño rúnico|tecido rúnico|étoffe runique|runenstoff
thanks for|gracias por|obrigado por|merci pour|danke für
quest giver|npc de la misión/dador de misión|npc da missão|donneur de quête|questgeber
is out of mana|está sin maná|está sem mana|n'a plus de mana|hat kein mana mehr
out of mana|sin maná|sem mana|plus de mana|kein mana mehr
not yet|todavía no|ainda não|pas encore|noch nicht
i'm coming|ya voy|tô indo/já vou|j'arrive/je viens|ich komme
tonight|esta noche|hoje à noite/hoje a noite|ce soir|heute abend
later tonight|esta noche más tarde|mais tarde hoje à noite|plus tard ce soir|heute abend später
far away|lejos|longe|loin|weit weg
it's worth it|vale la pena|vale a pena|ça vaut le coup|es lohnt sich
worth it|vale la pena|vale a pena|ça vaut le coup|lohnt sich
i'll be back|vuelvo/ahora vuelvo|volto/já volto|je reviens|ich bin gleich zurück/bin gleich zurück/bin zurück
i will be back|vuelvo|volto|je reviens|ich bin gleich zurück
in it|ahí dentro/ahí|nele|dedans|rein/hinein
tell me|dime/decime|me diz/me fala|dis-moi|sag mir
with me|conmigo|comigo|avec moi|mit mir
with you|contigo|contigo/com você|avec toi|mit dir
with him|con él|com ele|avec lui|mit ihm
with her|con ella|com ela|avec elle|mit ihr
with us|con nosotros|com a gente/conosco|avec nous|mit uns
with them|con ellos|com eles|avec eux|mit ihnen
for me|para mí/pa mí|pra mim/para mim|pour moi|für mich
for you|para ti|pra você/para você|pour toi|für dich
for us|para nosotros|pra gente/para nós|pour nous|für uns
first aid|primeros auxilios|primeiros socorros|secourisme|erste hilfe
thunder bluff|cima del trueno|penhasco do trovão|les pitons-du-tonnerre|donnerfels
booty bay|bahía del botín|angra do butim|baie-du-butin|beutebucht
congrats|felicidades/felicitaciones/gz|parabéns/parabens/gz|félicitations/gg/bravo|glückwunsch/gz/gratz
welcome back|bienvenido de nuevo/wb|bem-vindo de volta/wb|re/bon retour|willkommen zurück/wb
never mind|no importa/olvídalo|deixa pra lá/esquece|laisse tomber/oublie|egal/vergiss es
by the way|por cierto|aliás/a propósito|au fait|übrigens
to be honest|la verdad/para ser honesto|na verdade/sendo sincero|franchement/honnêtement|ehrlich gesagt
in my opinion|en mi opinión/para mí|na minha opinião/pra mim|à mon avis/pour moi|meiner meinung nach
on my way|voy en camino/en camino|tô indo/a caminho|j'arrive/en route|bin unterwegs/unterwegs
let me|déjame|deixa eu|laisse-moi|lass mich
give me|dame|me dá/me da|donne-moi|gib mir
i'll tank|yo tanqueo/tanqueo yo|eu tanko/eu faço tank|je tank|ich tanke
i'll heal|yo curo/curo yo|eu curo/eu faço heal|je heal/je soigne|ich heile
can you share the quest|puedes compartir la misión|pode compartilhar a missão|tu peux partager la quête|kannst du die quest teilen
share the quest|comparte la misión|compartilha a missão|partage la quête|teil die quest
let the tank pull|deja que el tanque pullee|deixa o tank puxar|laisse le tank pull|lass den tank pullen
don't pull aggro|no robes aggro/no le quites aggro al tanque|não puxa aggro|prends pas l'aggro|zieht kein aggro
need heals|necesito cura/cura por favor|preciso de cura/cura aí|besoin de heal/heal svp|brauche heilung/heal bitte
need mana|necesito maná|preciso de mana|besoin de mana|brauche mana
wait here|espera aquí/esperad aquí|espera aqui|attends ici/attendez ici|warte hier/wartet hier
which way|por dónde|por onde/qual caminho|par où|wo lang/welcher weg
move|muévete/moveos|sai/mexe|bouge/bougez|lauf/beweg dich
out of the fire|sal del fuego|sai do fogo|sors du feu|raus aus dem feuer
run another|otra vez/repetimos/otra|mais uma/de novo/repete|on en refait une/encore une|noch eine runde/nochmal
one more run|una más|mais uma|encore une|noch eine runde
i'm back|ya volví/volví|voltei/to de volta|re/je suis de retour|bin wieder da/re
i'm afk|estoy afk|tô afk|je suis afk|bin afk
need to go|me tengo que ir|preciso ir|je dois y aller|muss los
good night everyone|buenas noches a todos|boa noite galera|bonne nuit à tous|gute nacht alle
how much gold|cuánto oro|quanto ouro|combien d'or/combien de po|wie viel gold
what's your price|cuánto pides|quanto você quer/qual o preço|ton prix/c'est combien|was willst du dafür
i'll buy it|lo compro|eu compro|je l'achète|ich kaufe es
i'll pay|yo pago/te pago|eu pago|je paie|ich zahle
too much|demasiado/mucho|muito/demais|trop|zu viel
deal|trato/hecho|fechado/feito|marché conclu/deal|abgemacht/deal
trade me|abre comercio/comercia conmigo|abre troca|fais-moi un échange/échange|handel mich an
open trade|abre el comercio|abre a troca|ouvre l'échange|öffne den handel
are you still selling|todavía vendes/sigues vendiendo|ainda tá vendendo/ainda vende|tu vends toujours|verkaufst du noch
is it still available|todavía está disponible/sigue disponible|ainda tá disponível|c'est toujours dispo|noch zu haben
where is the trainer|dónde está el entrenador|onde fica o treinador|où est le maître|wo ist der lehrer
i need this quest|necesito esta misión|preciso dessa missão|j'ai besoin de cette quête|ich brauche diese quest
anyone for|alguien para|alguém pra/alguém para|quelqu'un pour|jemand für
lf more|buscamos más/faltan|procurando mais|on cherche encore|suchen noch
how many|cuántos/cuántas|quantos/quantas|combien|wie viele
how many more|cuántos faltan|quantos faltam|il en manque combien|wie viele fehlen noch
we're full|estamos completos/lleno|tá cheio/fechou|on est complet/complet|voll/sind voll
one spot left|queda un hueco/falta uno|falta um/resta uma vaga|il reste une place|noch ein platz frei
what level are you|qué nivel eres/qué nivel tienes|qual seu nível/que level você é|t'es quel niveau/tu es niveau combien|welches level bist du
i'm level|soy nivel/soy lvl|sou nível/sou level|je suis niveau/je suis lvl|ich bin level/bin lvl
where are you from|de dónde eres|de onde você é|tu viens d'où|woher kommst du
i'm from canada|soy de canadá|sou do canadá|je viens du canada|ich komme aus kanada
nice to meet you|mucho gusto/encantado|prazer/prazer em conhecer|enchanté|freut mich
see you around|nos vemos por ahí|a gente se vê|à plus|man sieht sich
take care|cuídate|se cuida|prends soin de toi|pass auf dich auf
have a good one|que te vaya bien|valeu, boa|bonne continuation|mach's gut
no thanks|no gracias|não obrigado/não valeu|non merci|nein danke
maybe later|quizás luego/tal vez después|talvez depois|peut-être plus tard|vielleicht später
not now|ahora no|agora não|pas maintenant|nicht jetzt
i don't think so|no creo|acho que não|je pense pas/je ne crois pas|glaube nicht
i think so|creo que sí|acho que sim|je pense/je crois|glaube schon
me too|yo también/yo tb|eu também/eu tb|moi aussi|ich auch
same here|igual/lo mismo|mesma coisa/igual|pareil|ich auch/geht mir genauso
what happened|qué pasó|o que aconteceu/que houve|qu'est-ce qui s'est passé/il s'est passé quoi|was ist passiert
we wiped|nos morimos todos/wipe|morremos todos/wipamos|on a wipe|wir haben gewiped/wipe
let's try again|intentémoslo otra vez/otra vez|vamos tentar de novo|on réessaie|nochmal versuchen
you want to|quieres|você quer|tu veux|willst du
want to|quiero|quero|veux|will
group up|hacer grupo|fazer grupo|faire un groupe|gruppe machen
is that enough|es suficiente/alcanza|é o suficiente/dá|ça suffit/c'est assez|reicht das
up for|con ganas de|a fim de|chaud pour|lust auf/bock auf
left the group|salió del grupo/se fue del grupo|saiu do grupo|a quitté le groupe|hat die gruppe verlassen
leave the group|salir del grupo|sair do grupo|quitter le groupe|die gruppe verlassen
ready when you are|listo cuando quieras|pronto quando quiser|prêt quand tu veux|bereit wenn du es bist
"""

# r2: corrections for the most common words where the dictionary picked a bad sense (form=english)
OVERRIDE = {
"es": r"""
se=; su=his; sus=his; ser=be; así=like this; años=years; dos=two; entre=between; hasta=until; ni=nor; parte=part; uno=one; mejor=better
vida=life; cada=each; estado=been; año=year; cosas=things; tanto=so much; sea=is; había=there was; trabajo=work; durante=during; lugar=place
creo=I think; aunque=although; contra=against; cuenta=account; gobierno=government; país=country; casa=house; forma=way; sido=been; estar=be
tres=three; caso=case; días=days; momento=moment; parece=seems; pues=well; verdad=true; historia=story; mientras=while; veces=times; debe=must
tipo=type; mayor=bigger; tal=such; además=also; según=according to; acuerdo=agree; cualquier=any; dios=god; fueron=were; manera=way; unos=some
medio=half; partido=match; bajo=under; hacia=towards; sino=but; haber=have; mujer=woman; persona=person; será=will be; casi=almost; fin=end
hizo=did; pasado=past; cosa=thing; familia=family; lado=side; final=end; mujeres=women; punto=point; alguna=some; equipo=team; guerra=war
ante=before; embargo=however; sin embargo=however; favor=favor; importante=important; información=info; pasa=happens; semana=week; dinero=money
ejemplo=example; millones=millions; ti=you; madre=mother; señor=sir; siendo=being; grandes=big; haciendo=doing; hombres=men; cambio=change
idea=idea; muerte=death; problemas=problems; tarde=late; tras=after; a través=through; meses=months; realidad=reality; algún=some; amor=love
dicho=said; eran=were; frente=in front; incluso=even; real=real; cuatro=four; hijo=son; tema=topic; varios=several; niños=kids; llegar=arrive
mano=hand; paso=step; posible=possible; proyecto=project; sigue=keeps; unidos=united; uso=use; cierto=true; razón=reason; mayoría=most
padre=father; seguridad=safety; tierra=ground; visto=seen; único=only; cuerpo=body; segundo=second; unas=some; cabeza=head; foto=photo
haya=there is; mil=thousand; palabras=words; pasar=pass; situación=situation; datos=data; dejar=leave; sentido=sense; cinco=five; hijos=kids
mes=month; largo=long; ningún=no; orden=order; puesto=spot; realmente=really; alto=high; demás=others; dicen=they say; diferentes=different
dejame=let me; déjame=let me; espera=wait; esperen=wait; ven=come; vengan=come; mira=look; mirá=look; oye=hey; vamos=let's go; vete=go away
nadie=nobody; nunca=never; siempre=always; ahora=now; luego=later; antes=before; después=after; aquí=here; allá=there; donde=where; cuando=when
juego=game; juegos=games; jugar=play; nivel=level; niveles=levels; oro=gold; plata=silver; cobre=copper; bolsa=bag; armadura=armor; arma=weapon
""",
"pt": r"""
ao=to the; à=to the; às=to the; aos=to the; pelo=by the; pela=by the; pelos=by the; pelas=by the; até=until; te=you; anos=years; entre=between
assim=like this; casa=house; foram=were; ano=year; apenas=only; dois=two; nem=nor; deus=god; durante=during; estado=been; forma=way; seja=is
dias=days; maior=bigger; será=will be; qualquer=any; acho=I think; sendo=being; mãe=mother; rio=river; segundo=second; além=besides; caso=case
após=after; duas=two; meio=half; tipo=like; mulher=woman; enquanto=while; fez=did; lugar=place; sido=been; volta=back; conta=account; fim=end
acordo=agreement; pessoa=person; através=through; quase=almost; tanto=so much; pai=father; filho=son; pois=because; disso=of that; fazendo=doing
dele=his; direito=right; mil=thousand; frente=front; tarde=afternoon; local=local; morte=death; segunda=second; projeto=project; teve=had
dela=her; partir=leave; alguma=some; comigo=with me; embora=although; centro=center; deixar=leave; essas=these; filme=movie; havia=there was
mal=bad; sob=under; lhe=you; certo=right; equipe=team; neste=in this; terra=ground; mulheres=women; crianças=kids; deste=of this; fosse=was
deu=gave; ficou=stayed; cerca=about; desta=of this; meses=months; algum=some; dessa=of that; grandes=big; início=start; passar=pass
relação=relation; tal=such; deles=their; existe=there is; atenção=attention; chegar=arrive; desse=of that; fotos=photos; informações=info
quais=which; quiser=want; rede=network; apesar=despite; começou=started; homens=men; maneira=way; nesse=in that; empresa=company; força=strength
vídeo=video; vidas=lives; jogo=game; jogos=games; jogar=play; nível=level; ouro=gold; prata=silver; cobre=copper; bolsa=bag; arma=weapon
olha=look; espera=wait; vem=come; vamos=let's go; ninguém=nobody; nunca=never; sempre=always; agora=now; depois=after; antes=before
""",
"fr": r"""
l=the; d=of; qu=that; j=I; n=; s=; m=me; se=; son=his; y=there; comme=like; être=be; sa=his; été=been; ses=his; lui=him; deux=two; leur=their
entre=between; ans=years; autres=others; contre=against; sous=under; vie=life; dont=of which; soit=either; leurs=their; chez=at; ainsi=so
pays=country; sera=will be; parce=because; trois=three; vu=seen; cas=case; chose=thing; partie=part; eu=had; mal=bad; fin=end; mieux=better
pendant=during; puis=then; année=year; ceux=those; plusieurs=several; jours=days; mois=months; vers=towards; histoire=story; années=years
travail=work; compte=account; état=state; cours=course; reste=rest; celui=the one; chaque=each; personnes=people; femme=woman; également=also
point=point; seul=alone; eux=them; lieu=place; lors=during; vrai=true; droit=right; selon=according to; coup=hit; mettre=put; serait=would be
pense=think; quelque=some; tant=so much; maison=house; tête=head; étaient=were; aurait=would have; enfants=kids; famille=family; suite=after
assez=enough; besoin=need; demande=ask; genre=like; trouve=find; celle=the one; côté=side; passe=pass; raison=reason; sens=sense; ailleurs=elsewhere
certains=some; ci=this; devant=in front; jeu=game; jeux=games; soir=evening; souvent=often; effet=effect; jusqu'à=until; ni=nor; surtout=especially
équipe=team; choses=things; enfin=finally; nombre=number; porte=door; ensemble=together; hommes=men; femmes=women; mère=mother; passer=pass
aucun=none; parti=gone; pris=taken; père=father; rapport=report; dès=from; pu=could; autant=as much; face=face; fille=girl; fut=was; passé=past
pourrait=could; quatre=four; semaine=week; seule=alone; accord=agreement; donne=give; ligne=line; cause=cause; crois=think; début=start; fils=son
jeune=young; mis=put; aucune=none; façon=way; projet=project; conseil=advice; idée=idea; notamment=especially; tour=turn; vue=view; dessus=on top
meilleur=best; corps=body; ensuite=then; forme=shape; plutôt=rather; arrive=arrive; avaient=had; chef=boss; fort=strong; tard=late; ayant=having
main=hand; terre=ground; matin=morning; mise=put; plan=plan; type=guy; afin=so that; ah=ah; belle=beautiful; choix=choice; long=long; retour=return
yeux=eyes; journée=day; devrait=should; donné=given; grâce=thanks to; niveau=level; or=gold; po=gold; pa=silver; sac=bag; arme=weapon; armure=armor
""",
"de": r"""
sich=; als=than; werden=will; um=at; sein=be; durch=through; bis=until; doch=but; ihr=you; wurde=was; keine=no; muss=must; uns=us; unter=under
hatte=had; ihre=her; gegen=against; seine=his; ab=from; ganz=quite; damit=so that; beim=at the; zwei=two; eines=one; kein=no; seit=since; soll=should
selbst=even; menschen=people; nun=now; leben=life; jahr=year; ob=whether; ihm=him; ihn=him; jahren=years; seiner=his; zwischen=between; jahre=years
diesem=this; wurden=were; dabei=with it; müssen=must; sondern=but; erst=only; ersten=first; ihrer=her; lassen=let; sollte=should; weiter=further
ihnen=them; ihren=their; wohl=probably; drei=three; seinen=his; dazu=to that; diesen=this; euch=you; hätte=would have; sei=be; könnte=could
sowie=as well as; ins=into the; steht=stands; während=while; deutschen=german; ende=end; uhr=o'clock; wegen=because of; besser=better
einmal=once; frau=woman; gemacht=done; genau=exactly; gar=at all; konnte=could; neuen=new; seinem=his; etwa=about; recht=right; kinder=kids
geld=money; keinen=no; lange=long; teil=part; allem=all; beiden=both; davon=of it; eigentlich=actually; richtig=right; arbeit=work; denen=them
zurück=back; jedoch=however; grosse=big; grossen=big; große=big; großen=big; liegt=lies; zusammen=together; fall=case; gab=gave; frauen=women
ihrem=her; kam=came; darauf=on it; hatten=had; letzten=last; schön=nice; sogar=even; vielen=many; vielen dank=thanks a lot; worden=been; zwar=admittedly
allerdings=however; art=kind; sollen=should; darf=may; jeden=every; stehen=stand; wollte=wanted; ganze=whole; seite=side; spiel=game; weitere=more
heisst=means; heißt=means; liebe=love; oft=often; sagte=said; fragen=ask; land=country; neben=next to; statt=instead; gehört=belongs; lässt=lets
platz=spot; besonders=especially; geschichte=story; darüber=about it; deren=whose; hin=there; vier=four; gesagt=said; kurz=short; sonst=otherwise
gesehen=seen; familie=family; ging=went; haus=house; sollten=should; arbeiten=work; bild=picture; bleibt=stays; eigenen=own; je=ever
möglich=possible; deshalb=that's why; eben=just; gewesen=been; glaube=think; polizei=police; ausserdem=also; außerdem=also; beide=both; ganzen=whole
leider=unfortunately; musste=had to; stellen=put; tage=days; woche=week; würden=would; besten=best; bleiben=stay; daher=so; grund=reason; kaum=hardly
namen=names; daran=on it; halt=just; stand=stood; thema=topic; beispiel=example; genug=enough; allein=alone; dessen=whose; direkt=directly
halten=hold; kleinen=small; solche=such; zeigt=shows; überhaupt=at all; anders=different; abend=evening; dank=thanks; ebenfalls=also; eher=rather
hinter=behind; mag=like; alten=old; spieler=player; stufe=level; gold=gold; silber=silver; kupfer=copper; tasche=bag; waffe=weapon; rüstung=armor
""",
}

# WoW words the English spell check / autocorrect must know (never "corrected")
WOW_WORDS = """orgrimmar stormwind ironforge darnassus undercity thunder bluff barrens durotar mulgore tirisfal silverpine westfall
redridge duskwood stranglethorn tanaris feralas azshara winterspring silithus ungoro un'goro felwood ashenvale stonetalon desolace
dustwallow hinterlands arathi alterac hillsbrad wetlands loch modan morogh elwynn teldrassil darkshore badlands searing steppes
blasted burning plaguelands moonglade booty bay gadgetzan ratchet everlook crossroads tarren mill southshore menethil auberdine astranaar
deadmines gnomeregan maraudon uldaman scholomance stratholme naxxramas onyxia ragnaros hakkar nefarian zul'gurub zul'farrak ahn'qiraj
blackrock blackwing razorfen wailing shadowfang blackfathom stockade scarlet monastery molten dire maul sunken
thrall jaina sylvanas cairne vol'jin garrosh varian anduin tyrande malfurion illidan arthas
murloc murlocs kobold kobolds defias quilboar centaur harpy furbolg gnoll gnolls ogre ogres troll trolls tauren undead orc orcs gnome
gnomes dwarf dwarves goblin goblins nightelf draenei worgen
aggro mobs mob adds wipe wiped wipes pug pugs ninja ninjaed reroll alt alts twink hearth hearthstone talents macro macros addon addons
ilvl buff buffs debuff debuffs dot dots hot hots kite kiting oom nerf nerfed spec respec mounts mounted summon summoning soulstone
healthstone rez rezz res ress ressed bres taunt taunts interrupt kick cc'd sheep sheeped polymorph sap sapped stun stunned fear feared
mana rage energy runic warrior paladin hunter rogue priest shaman mage warlock druid monk deathknight dk dh evoker
loot looted looting lootable quest quests questing questline dungeon dungeons raid raids raiding instance instances guild guildie
guildies lfg lfm wts wtb dps healer healers tank tanks tanking healing ah auction mailbox innkeeper flightpath fp gryphon wyvern
gold silver copper honor rep reputation exalted revered honored friendly neutral hostile hated epic epics rare rares bis
enchant enchanting enchanter alchemy alchemist herbalism herbalist mining miner skinning skinner tailoring tailor leatherworking
blacksmithing blacksmith engineering engineer jewelcrafting inscription fishing cooking firstaid bandage bandages"""

# ---------------------------------------------------------------------------------------------
# r3 (2026-12-08): grammar data
# English irregular verbs: base past past-participle
EN_IRREG = """be was been; have had had; do did done; go went gone; get got got; make made made; say said said; see saw seen
come came come; take took taken; give gave given; know knew known; think thought thought; find found found; tell told told
leave left left; feel felt felt; bring brought brought; buy bought bought; sell sold sold; pay paid paid; lose lost lost
win won won; run ran run; fall fell fallen; send sent sent; spend spent spent; build built built; hold held held; keep kept kept
meet met met; put put put; set set set; let let let; hit hit hit; cut cut cut; read read read; hear heard heard; stand stood stood
understand understood understood; forget forgot forgotten; begin began begun; break broke broken; choose chose chosen
drink drank drunk; drive drove driven; eat ate eaten; fly flew flown; grow grew grown; ride rode ridden; rise rose risen
speak spoke spoken; steal stole stolen; swim swam swum; throw threw thrown; wear wore worn; write wrote written; fight fought fought
catch caught caught; teach taught taught; sleep slept slept; leave left left; lead led led; hide hid hidden; shoot shot shot
sit sat sat; bite bit bitten; blow blew blown; draw drew drawn; forgive forgave forgiven; freeze froze frozen; hang hung hung
lay laid laid; lend lent lent; light lit lit; mean meant meant; seek sought sought; shake shook shaken; shine shone shone
sing sang sung; sink sank sunk; slide slid slid; spin spun spun; stick stuck stuck; strike struck struck; swear swore sworn
sweep swept swept; tear tore torn; wake woke woken; can could could; will would would; die died died; kill killed killed"""

# Spanish / Portuguese simple past (I, you, he/she/it, we, you all, they) - irregular verbs
PAST = {
"es": """ser:fui fuiste fue fuimos fuisteis fueron; ir:fui fuiste fue fuimos fuisteis fueron; estar:estuve estuviste estuvo estuvimos estuvisteis estuvieron
tener:tuve tuviste tuvo tuvimos tuvisteis tuvieron; hacer:hice hiciste hizo hicimos hicisteis hicieron; poder:pude pudiste pudo pudimos pudisteis pudieron
querer:quise quisiste quiso quisimos quisisteis quisieron; saber:supe supiste supo supimos supisteis supieron; venir:vine viniste vino vinimos vinisteis vinieron
decir:dije dijiste dijo dijimos dijisteis dijeron; dar:di diste dio dimos disteis dieron; ver:vi viste vio vimos visteis vieron
poner:puse pusiste puso pusimos pusisteis pusieron; traer:traje trajiste trajo trajimos trajisteis trajeron; morir:morí moriste murió morimos moristeis murieron
dormir:dormí dormiste durmió dormimos dormisteis durmieron; pedir:pedí pediste pidió pedimos pedisteis pidieron; seguir:seguí seguiste siguió seguimos seguisteis siguieron
jugar:jugué jugaste jugó jugamos jugasteis jugaron; empezar:empecé empezaste empezó empezamos empezasteis empezaron; pagar:pagué pagaste pagó pagamos pagasteis pagaron
buscar:busqué buscaste buscó buscamos buscasteis buscaron; llegar:llegué llegaste llegó llegamos llegasteis llegaron; sacar:saqué sacaste sacó sacamos sacasteis sacaron
leer:leí leíste leyó leímos leísteis leyeron; caer:caí caíste cayó caímos caísteis cayeron; oír:oí oíste oyó oímos oísteis oyeron; conseguir:conseguí conseguiste consiguió conseguimos conseguisteis consiguieron""",
"pt": """ser:fui foi foi fomos foram foram; ir:fui foi foi fomos foram foram; estar:estive esteve esteve estivemos estiveram estiveram
ter:tive teve teve tivemos tiveram tiveram; fazer:fiz fez fez fizemos fizeram fizeram; poder:pude pôde pôde pudemos puderam puderam
querer:quis quis quis quisemos quiseram quiseram; saber:soube soube soube soubemos souberam souberam; vir:vim veio veio viemos vieram vieram
dizer:disse disse disse dissemos disseram disseram; dar:dei deu deu demos deram deram; ver:vi viu viu vimos viram viram
trazer:trouxe trouxe trouxe trouxemos trouxeram trouxeram; pôr:pus pôs pôs pusemos puseram puseram; ficar:fiquei ficou ficou ficamos ficaram ficaram
pagar:paguei pagou pagou pagamos pagaram pagaram; jogar:joguei jogou jogou jogamos jogaram jogaram; chegar:cheguei chegou chegou chegamos chegaram chegaram
buscar:busquei buscou buscou buscamos buscaram buscaram; começar:comecei começou começou começamos começaram começaram""",
}
# "was / were" (a state: I was afk, we were in the dungeon)
WAS = {"es": "estaba estabas estaba estábamos estabais estaban", "pt": "estava estava estava estávamos estavam estavam",
       "fr": "étais étais était étions étiez étaient", "de": "war warst war waren wart waren"}
# French past participles that aren't -é / -i / -u, and verbs that take "être"
FR_PART = """avoir:eu; obtenir:obtenu; tenir:tenu; être:été; faire:fait; pouvoir:pu; vouloir:voulu; savoir:su; venir:venu; revenir:revenu; devenir:devenu; dire:dit
voir:vu; prendre:pris; comprendre:compris; apprendre:appris; mettre:mis; devoir:dû; mourir:mort; ouvrir:ouvert; offrir:offert
tenir:tenu; connaître:connu; croire:cru; lire:lu; boire:bu; vivre:vécu; naître:né; écrire:écrit; conduire:conduit; plaire:plu
pleuvoir:plu; courir:couru; recevoir:reçu; asseoir:assis; suivre:suivi; rire:ri; peindre:peint; craindre:craint; joindre:joint"""
FR_ETRE = "aller venir revenir devenir partir sortir arriver mourir rester tomber entrer rentrer naître monter descendre retourner passer"
# German past participles (irregular / no ge-) and verbs that take "sein"
DE_PART = """sein:gewesen; haben:gehabt; werden:geworden; gehen:gegangen; kommen:gekommen; sterben:gestorben; finden:gefunden
sehen:gesehen; geben:gegeben; nehmen:genommen; sprechen:gesprochen; helfen:geholfen; essen:gegessen; fahren:gefahren
laufen:gelaufen; lesen:gelesen; trinken:getrunken; verlieren:verloren; gewinnen:gewonnen; bekommen:bekommen; vergessen:vergessen
wissen:gewusst; denken:gedacht; bringen:gebracht; bleiben:geblieben; schreiben:geschrieben; fallen:gefallen; treffen:getroffen
ziehen:gezogen; schlagen:geschlagen; rennen:gerannt; fliegen:geflogen; kennen:gekannt; nennen:genannt; liegen:gelegen; sitzen:gesessen
stehen:gestanden; verstehen:verstanden; tun:getan; können:gekonnt; wollen:gewollt; müssen:gemusst; schlafen:geschlafen
fangen:gefangen; halten:gehalten; heißen:geheißen; lassen:gelassen; rufen:gerufen; scheinen:geschienen; schießen:geschossen
singen:gesungen; springen:gesprungen; stehlen:gestohlen; tragen:getragen; waschen:gewaschen; werfen:geworfen; ziehen:gezogen
beginnen:begonnen; bitten:gebeten; brechen:gebrochen; empfehlen:empfohlen; entscheiden:entschieden; erhalten:erhalten"""
DE_SEIN = "sein werden gehen kommen sterben fahren laufen fallen rennen bleiben fliegen reisen springen aufstehen ankommen wegfahren losgehen passieren"
# French feminine adjectives that don't just add -e
FR_FEM = """complet:complète; secret:secrète; inquiet:inquiète; cher:chère; premier:première; dernier:dernière; bon:bonne; gros:grosse; beau:belle; nouveau:nouvelle; vieux:vieille; blanc:blanche; long:longue; frais:fraîche; fou:folle
mou:molle; doux:douce; faux:fausse; roux:rousse; gentil:gentille; pareil:pareille; sec:sèche; public:publique; grec:grecque
favori:favorite; malin:maligne; épais:épaisse; bas:basse; las:lasse; gras:grasse"""
# German verbs whose object is dative (helfen -> mir, dir)
DE_DATIVE_VERBS = "helfen danken folgen antworten gehören gefallen glauben gratulieren schaden vertrauen zuhören fehlen passen schmecken"
# Spanish / French verbs whose person-object is indirect (le / lui): give, tell, send, write, show
ES_INDIRECT = "dar decir enviar mandar escribir mostrar pasar prestar vender comprar pagar traer"
FR_INDIRECT = "donner dire envoyer écrire montrer passer prêter vendre parler répondre téléphoner"

# r3: words that are a noun AND a verb in English: the verb form, used after I / you / can / will / to / please...
VERB_ROWS = r"""
put|poner|colocar|mettre|legen
tell|decir|dizer|dire|sagen
call|llamar|chamar|appeler|rufen
learn|aprender|aprender|apprendre|lernen
get|conseguir|pegar|obtenir|bekommen
come|venir|vir|venir|kommen
go|ir|ir|aller|gehen
give|dar|dar|donner|geben
buy|comprar|comprar|acheter|kaufen
find|encontrar|achar|trouver|finden
kill|matar|matar|tuer|töten
see|ver|ver|voir|sehen
help|ayudar|ajudar|aider|helfen
run|hacer|fazer|faire|machen
play|jugar|jogar|jouer|spielen
trade|comerciar|trocar|échanger|handeln
fight|luchar|lutar|combattre|kämpfen
look|mirar|olhar|regarder|schauen
use|usar|usar|utiliser|benutzen
start|empezar|começar|commencer|anfangen
finish|terminar|terminar|finir|beenden
pull|pullear|puxar|puller|pullen
heal|curar|curar|soigner|heilen
loot|lootear|lootar|looter|looten
farm|farmear|farmar|farmer|farmen
tank|tanquear|tankar|tanker|tanken
need|necesitar|precisar|avoir besoin|brauchen
love|amar|amar|aimer|lieben
wait|esperar|esperar|attendre|warten
lose|perder|perder|perdre|verlieren
win|ganar|ganhar|gagner|gewinnen
leave|irse|sair|partir|gehen
will|ir a|ir|aller|werden
check|revisar|verificar|vérifier|prüfen
drop|dropear|dropar|dropper|droppen
sell|vender|vender|vendre|verkaufen
"""
GENDER_EXTRA = {
 "es": "partida:f recompensa:f montura:f mascota:f llave:f calle:f noche:f gente:f muerte:f suerte:f parte:f sangre:f carne:f nave:f clase:f fe:f leche:f piel:f sal:f flor:f miel:f mano:f foto:f moto:f vez:f luz:f paz:f voz:f cruz:f nariz:f raíz:f red:f pared:f sed:f torre:f base:f frase:f clave:f nieve:f fuente:f mente:f serpiente:f tarde:f imagen:f razón:f hambre:f",
 "pt": "chave:f noite:f gente:f morte:f sorte:f parte:f carne:f classe:f fome:f mão:f flor:f vez:f luz:f paz:f voz:f cruz:f cor:f dor:f rede:f parede:f sede:f torre:f base:f frase:f ordem:f arte:f",
 "fr": "quête:f clé:f épée:f armure:f guilde:f run:f récompense:f monture:f",
 "de": "mana:n auktionshaus:n briefkasten:m leinenstoff:m wollstoff:m seidenstoff:m magiestoff:m runenstoff:m leiter:m questgeber:m abend:m tank:m run:m heiler:m belohnung:f angeln:n reittier:n begleiter:m tier:n kochkunst:f quest:f gruppe:f ini:f instanz:f gilde:f dungeon:m raid:m boss:m tank:m heiler:m gold:n item:n level:n mount:n schwert:n schlüssel:m",
}

# r4: noun sense of noun-or-verb words, used after a / the / my / great ...
NOUN_ROWS = r"""
run|partida|run|run|run
fight|pelea|luta|combat|kampf
trade|intercambio|troca|échange|handel
heal|curación|cura|soin|heilung
start|inicio|início|début|anfang
help|ayuda|ajuda|aide|hilfe
win|victoria|vitória|victoire|sieg
loot|botín|loot|butin|beute
use|uso|uso|utilisation|nutzung
look|vistazo|olhada|coup d'œil|blick
drop|drop|drop|drop|drop
pull|pull|pull|pull|pull
"""
# r4: was/were with "ser" (a lasting quality) - es / pt; "fue / foi" for it / that
SER_WAS = {"es": "era eras era éramos erais eran", "pt": "era era era éramos eram eram"}
SER_IT = {"es": "fue", "pt": "foi"}
# r4: Spanish negative orders ("don't put" -> "no pongas"): tú subjunctive of irregular verbs
ES_SUBJ = """poner:pongas; hacer:hagas; decir:digas; tener:tengas; venir:vengas; salir:salgas; ir:vayas; ser:seas; dar:des; ver:veas
traer:traigas; conocer:conozcas; buscar:busques; pagar:pagues; llegar:llegues; jugar:juegues; empezar:empieces; tocar:toques
mover:muevas; perder:pierdas; volver:vuelvas; dormir:duermas; pedir:pidas; seguir:sigas; cerrar:cierres; pensar:pienses
querer:quieras; poder:puedas; contar:cuentes; encontrar:encuentres; morir:mueras; atacar:ataques; sacar:saques; pullear:pullees
lootear:looteés; olvidar:olvides; esperar:esperes; ir:vayas; correr:corras; preocuparse:te preocupes"""
# r4: gerunds (-ing) that don't follow the rules
ES_GER = "ir:yendo; leer:leyendo; decir:diciendo; venir:viniendo; dormir:durmiendo; morir:muriendo; pedir:pidiendo; seguir:siguiendo; poder:pudiendo; traer:trayendo; oír:oyendo; caer:cayendo; construir:construyendo"
PT_GER = "pôr:pondo; ir:indo; vir:vindo"
# r4: German comparatives with an umlaut
DE_COMP = "groß:größer; alt:älter; jung:jünger; lang:länger; kurz:kürzer; stark:stärker; kalt:kälter; warm:wärmer; hoch:höher; gut:besser; viel:mehr; nah:näher; arm:ärmer; scharf:schärfer; schwach:schwächer; dumm:dümmer; klug:klüger; teuer:teurer; dunkel:dunkler"

# r4: never treated as adjectives (prepositions, adverbs, quantity words handled by their own rules)
NOT_ADJ = """in on out up down off over under some any more most much less least very just so too enough then there here about like
near back away inside outside worth only also still even such what which whose either neither no yes ok okay"""
