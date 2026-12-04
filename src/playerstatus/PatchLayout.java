// Adds the "NextLevel" row to an FFDec XML export of menu\playerstatus.gfx.
// Run directly with JDK 11+ (no compile step):  java src/playerstatus/PatchLayout.java in.xml out.xml
//
// Changes:
//  1. Copies the stat-row symbol used by the Blood Echoes ("Soul") row. Every stat row is
//     a copy of that symbol, so only a new copy can be changed: its label field is renamed
//     from Text_0 to StaticText_10202, which makes the game fill it with menu text 10202
//     ("Required") in the current language, as it does for the screen title.
//  2. Adds a copy of the Soul row named NextLevel, using the new symbol, in the empty
//     slot below it.

import java.io.File;
import java.util.ArrayList;
import java.util.List;
import javax.xml.parsers.DocumentBuilderFactory;
import javax.xml.transform.OutputKeys;
import javax.xml.transform.TransformerFactory;
import javax.xml.transform.dom.DOMSource;
import javax.xml.transform.stream.StreamResult;
import org.w3c.dom.Attr;
import org.w3c.dom.Document;
import org.w3c.dom.Element;
import org.w3c.dom.NamedNodeMap;
import org.w3c.dom.NodeList;

public class PatchLayout {

    static final String LABEL_NAME = "StaticText_10202"; // menu text 10202 = "Required"
    static final String ROW_NAME = "NextLevel";
    static final String ROW_DEPTH = "207";               // free depth between Soul (204) and San (211)
    static final String ROW_Y = "6420";                  // y = 321 px in twips, midway between Soul and San

    public static void main(String[] args) throws Exception {
        if (args.length != 2) {
            System.err.println("usage: java PatchLayout.java <in.xml> <out.xml>");
            System.exit(2);
        }
        Document doc = DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(new File(args[0]));
        List<Element> items = elements(doc.getElementsByTagName("item"));

        // The Blood Echoes row, and the stat-row symbol (a sprite definition) it uses.
        Element soulRow = only(items, e -> e.getAttribute("type").startsWith("PlaceObject")
                && e.getAttribute("name").equals("Soul"), "Soul row");
        String symbolId = soulRow.getAttribute("characterId");
        Element symbol = only(items, e -> e.getAttribute("type").equals("DefineSpriteTag")
                && e.getAttribute("spriteId").equals(symbolId), "stat-row symbol " + symbolId);
        String newId = String.valueOf(maxCharacterId(items) + 1);

        // 1. Copy the symbol; rename the copy's label field.
        Element newSymbol = (Element) symbol.cloneNode(true);
        newSymbol.setAttribute("spriteId", newId);
        List<Element> labels = new ArrayList<>();
        for (Element e : elements(newSymbol.getElementsByTagName("item"))) {
            if (e.getAttribute("name").equals("Text_0")) labels.add(e);
        }
        if (labels.isEmpty()) fail("label field Text_0 not found in stat-row symbol " + symbolId);
        for (Element label : labels) label.setAttribute("name", LABEL_NAME);
        insertAfter(newSymbol, symbol);  // definitions must come before they are used

        // 2. Copy the Soul row; point it at the new symbol and move it into place.
        Element row = (Element) soulRow.cloneNode(true);
        row.setAttribute("characterId", newId);
        row.setAttribute("name", ROW_NAME);
        row.setAttribute("depth", ROW_DEPTH);
        Element matrix = only(elements(row.getElementsByTagName("matrix")), e -> true, "row position");
        matrix.setAttribute("translateY", ROW_Y);
        insertAfter(row, soulRow);

        var out = TransformerFactory.newInstance().newTransformer();
        out.setOutputProperty(OutputKeys.ENCODING, "UTF-8");  // no BOM; FFDec rejects one
        out.transform(new DOMSource(doc), new StreamResult(new File(args[1])));
        System.out.println("Added row \"" + ROW_NAME + "\" below Blood Echoes (stat-row symbol #" + symbolId
                + " copied as #" + newId + ", label renamed to " + LABEL_NAME + ")");
    }

    // Highest id used by any definition, so the new symbol gets a free one.
    static int maxCharacterId(List<Element> items) {
        int max = 0;
        for (Element e : items) {
            NamedNodeMap attrs = e.getAttributes();
            for (int i = 0; i < attrs.getLength(); i++) {
                Attr a = (Attr) attrs.item(i);
                if (a.getName().matches("characterID|characterId|spriteId|shapeId|fontId") && a.getValue().matches("\\d+")) {
                    max = Math.max(max, Integer.parseInt(a.getValue()));
                }
            }
        }
        return max;
    }

    static List<Element> elements(NodeList nodes) {
        List<Element> list = new ArrayList<>();
        for (int i = 0; i < nodes.getLength(); i++) list.add((Element) nodes.item(i));
        return list;
    }

    static Element only(List<Element> items, java.util.function.Predicate<Element> test, String what) {
        List<Element> found = items.stream().filter(test).toList();
        if (found.size() != 1) fail("expected one " + what + ", found " + found.size() + "; has playerstatus.gfx changed?");
        return found.get(0);
    }

    static void insertAfter(Element node, Element ref) {
        ref.getParentNode().insertBefore(node, ref.getNextSibling());
    }

    static void fail(String message) {
        System.err.println("PatchLayout: " + message);
        System.exit(1);
    }
}
