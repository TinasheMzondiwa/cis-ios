//
//  HymnalColors.swift
//  ChristInSong
//
//  Created by Tinashe Mzondiwa on 2026-11-25.
//

import Foundation

enum HymnalColors {
    static func hex(for key: String) -> String {
        switch key.lowercased() {
        case "english", "cis":
            return "#7A263A" // Maroon — Christ In Song
        case "tswana":
            return "#A66A2E" // Ochre — Keresete Mo Kopelong
        case "sotho":
            return "#52427A" // Indigo — Keresete Pineng
        case "chichewa":
            return "#2F6385" // Blue — Khristu Mu Nyimbo
        case "tonga":
            return "#26766F" // Teal — Kristu Mu Nyimbo
        case "shona":
            return "#805438" // Brown — Kristu MuNzwiyo
        case "venda":
            return "#75509A" // Purple — Ngosha YaDzingosha
        case "swahili":
            return "#3F7045" // Green — Nyimbo Za Kristo
        case "ndebele":
            return "#A84B36" // Rust — UKrestu Esihlabelelweni
        case "xhosa", "isixhosa":
            return "#364F7D" // Navy — UKristu Engomeni
        case "xitsonga":
            return "#873F67" // Berry — Risima Ra Vuyimbeleri
        case "gikuyu", "kikuyu":
            return "#72752F" // Olive — Nyimbo cia Agendi
        case "abagusii":
            return "#8B3C4A" // Rose — Ogotera kw'ogotogia Nyasae
        case "dholuo":
            return "#436E8B" // Denim — Wende Nyasaye
        case "sdah":
            return "#2F557F" // Blue — SDA Hymnal
        case "kinyarwanda":
            return "#596A3D" // Moss — Indirimbo Zo Guhimbaza Imana
        case "pt", "portuguese":
            return "#1F696D" // Teal — Hinàrio Adventista Do Sétiomo Dia
        case "es", "español", "spanish":
            return "#303238" // Charcoal — Himnario Adventista
        case "dg", "français", "french":
            return "#9A5C2F" // Burnt orange — Donnez-Lui Gloire
        case "ru", "russian":
            return "#673F73" // Plum — Гимн адвентистов седьмого дня
        case "tumbuka":
            return "#457C61" // Jade — Nyimbo za Mpingo wa SDA
        case "sepedi":
            return "#96616D" // Dusty rose — Kreste Ka Kopelo
        case "icibemba":
            return "#956B39" // Gold — Kristu Mu Nyimbo
        case "afrikaans", "adventlofliedere":
            return "#8C5A2B" // Warm Leather
        case "twi":
            return "#8F6030" // Amber Gold
        case "luganda":
            return "#2E6B5E" // Deep Forest Teal — Enyimba Za Kristo
        case "silozi":
            return "#7B4B3A" // Warm Mahogany — Kelesite Mwa Lipina
        default:
            let defaultPalette = [
                "#7A263A", "#A66A2E", "#52427A", "#2F6385", "#26766F",
                "#805438", "#75509A", "#3F7045", "#A84B36", "#364F7D"
            ]
            let idx = abs(key.hashValue) % defaultPalette.count
            return defaultPalette[idx]
        }
    }
}
