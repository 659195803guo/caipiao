import Foundation
import Testing
@testable import SSQCore

@Suite("HistoryParser Multi-Source Tests")
struct HistoryParserTests {
    @Test("Parses 500.com HTML with inline HTML comments and 5-digit issue normalization")
    func parse500Html() {
        let html = """
        <table>
          <tr class="t_tr1">
            <td>03001</td>
            <td>10</td><td>11</td><td>12</td><td>13</td><td>26</td><td>28</td>
            <td>11</td>
            <!--<td>2</td>-->
            <td>0</td>
            <td>10,000,000</td>
            <td>2003-02-23</td>
          </tr>
          <tr class="t_tr1">
            <td>2026014</td>
            <td>01</td><!--<td>99</td>--><td>05</td><td>12</td><td>18</td><td>24</td><td>31</td>
            <td>08</td>
            <td>0</td>
            <td>1,650,000,000</td>
            <td>2026-02-01</td>
          </tr>
        </table>
        """
        let parsed = HistoryParser.parse500ComHTML(html)
        #expect(parsed.count == 2)
        // 按期号降序
        #expect(parsed[0].issue == "2026014")
        #expect(parsed[0].reds == [1, 5, 12, 18, 24, 31])
        #expect(parsed[0].blue == 8)
        #expect(parsed[0].isSpecialProvisionActive == true)

        #expect(parsed[1].issue == "2003001")
        #expect(parsed[1].date == "2003-02-23")
        #expect(parsed[1].isSpecialProvisionActive == false)
    }

    @Test("Parses CWL JSON and CSV/TXT legacy formats")
    func parseJsonAndCsv() {
        let cwl = """
        {"result":[{"code":"2026143","date":"2026-12-13(日)","red":"07,15,17,21,27,30","blue":"14","poolmoney":"1264834671"}]}
        """
        let parsedCwl = HistoryParser.parseAny(cwl)
        #expect(parsedCwl.count == 1)
        #expect(parsedCwl[0].issue == "2026143")
        #expect(parsedCwl[0].date == "2026-12-13")
        #expect(parsedCwl[0].reds == [7, 15, 17, 21, 27, 30])
        #expect(parsedCwl[0].blue == 14)

        let csv = """
        2026130,01,02,06,16,20,28,02,2026-11-12
        1,2026-11-10,2026129,03,09,16,20,25,30,05
        """
        let parsedCsv = HistoryParser.parseAny(csv)
        #expect(parsedCsv.count == 2)
        #expect(parsedCsv[0].issue == "2026130")
        #expect(parsedCsv[1].issue == "2026129")
        #expect(parsedCsv[1].blue == 5)
    }
}
