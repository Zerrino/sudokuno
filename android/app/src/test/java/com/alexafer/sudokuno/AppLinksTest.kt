package com.alexafer.sudokuno

import com.alexafer.sudokuno.kit.PuzzleCode
import com.alexafer.sudokuno.model.Challenge
import com.alexafer.sudokuno.ui.ShareContent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test
import org.w3c.dom.Element
import java.io.File
import javax.xml.parsers.DocumentBuilderFactory

/**
 * App Links : les liens https que le manifeste confie à l'app (`AndroidManifest.xml`) arrivent jusqu'à
 * `ShareContent.parseUrl` (MainActivity : `intent.dataString` → `linkFrom` → `pendingUrl` → `parseUrl`), et seulement eux.
 */
class AppLinksTest {
    private val android = "http://schemas.android.com/apk/res/android"
    private val d = "SKN1-D-0000-0003-NQK8-NN"
    private val code = PuzzleCode.parse(d)!!

    /** Un filtre VIEW du manifeste : ses hôtes, chemins exacts et préfixes. */
    private data class Filter(val autoVerify: Boolean, val schemes: Set<String>, val hosts: Set<String>,
                              val paths: Set<String>, val prefixes: Set<String>, val categories: Set<String>) {
        fun accepts(scheme: String, host: String, path: String): Boolean = scheme in schemes && host in hosts &&
            (paths.isEmpty() && prefixes.isEmpty() || path in paths || prefixes.any { path.startsWith(it) })
    }

    private val filters: List<Filter> by lazy {
        val doc = DocumentBuilderFactory.newInstance().apply { isNamespaceAware = true }.newDocumentBuilder()
            .parse(File("src/main/AndroidManifest.xml"))
        val nodes = doc.getElementsByTagName("intent-filter")
        (0 until nodes.length).map { nodes.item(it) as Element }.filter { f ->
            val actions = f.getElementsByTagName("action")
            (0 until actions.length).any { (actions.item(it) as Element).getAttributeNS(android, "name") == "android.intent.action.VIEW" }
        }.map { f ->
            fun attr(tag: String, name: String): Set<String> {
                val list = f.getElementsByTagName(tag)
                return (0 until list.length).mapNotNull { (list.item(it) as Element).getAttributeNS(android, name).takeIf { v -> v.isNotEmpty() } }.toSet()
            }
            Filter(f.getAttributeNS(android, "autoVerify") == "true", attr("data", "scheme"), attr("data", "host"),
                attr("data", "path"), attr("data", "pathPrefix"), attr("category", "name"))
        }
    }

    /** Ce que fait Android avec une URL : un des filtres l'accepte-t-il ? */
    private fun opensTheApp(url: String): Boolean {
        val u = java.net.URI(url)
        return filters.any { it.accepts(u.scheme, u.host, u.rawPath ?: "") }
    }

    @Test fun manifestDeclaresVerifiedHttpsLinks() {
        val verified = filters.filter { it.autoVerify }
        assertEquals(1, verified.size)
        val f = verified[0]
        assertEquals(setOf("https"), f.schemes)
        assertEquals(setOf("sudokuno.app"), f.hosts)
        assertEquals(setOf("/p"), f.paths)
        assertEquals(setOf("/p/"), f.prefixes)
        assertTrue(f.categories.containsAll(setOf("android.intent.category.DEFAULT", "android.intent.category.BROWSABLE")))
        // www : même chemin, hors vérification (assetlinks.json y répond par une redirection).
        assertTrue(filters.any { !it.autoVerify && it.hosts == setOf("www.sudokuno.app") && it.schemes == setOf("https") })
        // L'ancien schéma des messages de la 1.0.16 est gardé.
        assertTrue(filters.any { it.schemes == setOf("sudokuno") && it.hosts == setOf("p") })
    }

    @Test fun everyLinkTheManifestAcceptsReachesParseUrl() {
        val expected = ShareContent.Link(code, Challenge(402, 1))
        val urls = listOf(
            ShareContent.url(code, Challenge(402, 1)),                  // lien produit par l'app
            "https://sudokuno.app/p?c=$d&t=402&h=1",
            "https://www.sudokuno.app/p/?c=$d&t=402&h=1",
            "https://www.sudokuno.app/p?c=$d&t=402&h=1",
            "sudokuno://p/$d?t=402&h=1",
        )
        for (url in urls) {
            assertTrue("le manifeste confie $url à l'app", opensTheApp(url))
            val received = MainActivity.linkFrom(url)
            assertEquals(url, received)
            assertEquals(url, expected, ShareContent.parseUrl(received!!))
        }
        assertEquals(ShareContent.Link(code, null), ShareContent.parseUrl(MainActivity.linkFrom(ShareContent.url(code, null))!!))
    }

    @Test fun otherPagesOfTheSiteStayInTheBrowser() {
        // Réglages ouvre ces pages dans le navigateur : l'app ne doit pas les intercepter.
        for (url in listOf("https://sudokuno.app/", "https://sudokuno.app/privacy.html", "https://sudokuno.app/legal.html",
            "https://sudokuno.app/pp", "https://zerrino.github.io/sudokuno/p/?c=$d", "http://sudokuno.app/p/?c=$d")) {
            assertFalse(url, opensTheApp(url))
        }
        assertNull(MainActivity.linkFrom(null))
        assertNull(MainActivity.linkFrom(""))
    }
}
