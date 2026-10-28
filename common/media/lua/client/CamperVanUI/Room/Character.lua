-- A schematic occupant, not the game's worn/clothed 3D avatar.
local Character = {}
function Character.draw(draw)
    draw(.29,.17,.18,.13,"hair")
    draw(.31,.2,.15,.11,"skin")
    draw(.34,.31,.1,.05,"skin")
    draw(.27,.35,.27,.26,"shirt")
    draw(.22,.39,.065,.23,"skin")
    draw(.53,.39,.065,.23,"skin")
    draw(.29,.59,.1,.25,"trousers")
    draw(.42,.59,.1,.25,"trousers")
    draw(.28,.82,.12,.065,"charcoal")
    draw(.41,.82,.12,.065,"charcoal")
end
return Character
