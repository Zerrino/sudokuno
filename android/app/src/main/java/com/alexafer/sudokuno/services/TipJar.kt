package com.alexafer.sudokuno.services

import android.app.Activity
import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import com.alexafer.sudokuno.i18n.L
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.ConsumeParams
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.PurchasesUpdatedListener
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams

/**
 * Chargement d'une liste qui peut échouer (mêmes règles que `TipJar.load` sur iOS) : `loaded` seulement si le magasin a
 * répondu ; après un échec ou une réponse vide, un nouvel essai est permis.
 */
class StoreLoad<T> {
    var items by mutableStateOf<List<T>>(emptyList()); private set
    var loaded by mutableStateOf(false); private set
    var failed by mutableStateOf(false); private set
    var loading by mutableStateOf(false); private set

    /** Vrai si un essai doit partir maintenant (aucun en cours, rien d'affichable encore). */
    fun begin(): Boolean {
        if (loading || (loaded && items.isNotEmpty())) return false
        loading = true
        return true
    }
    fun succeed(list: List<T>) { items = list; loaded = true; failed = false; loading = false }
    fun fail() { if (loading) { failed = true; loading = false } }
}

/**
 * Pot à pourboires : dons facultatifs, produits « consommables » Google Play qui ne débloquent rien.
 * Identifiants identiques à iOS. « Montant libre » : l'achat multiple (quantité) se règle dans la fenêtre
 * de paiement Google Play, si l'option est activée sur le produit dans la console.
 */
class TipJar(context: Context) : PurchasesUpdatedListener {
    enum class Tip(val id: String) {
        SMALL("com.alexafer.sudokuno.tip.small"),
        MEDIUM("com.alexafer.sudokuno.tip.medium"),
        LARGE("com.alexafer.sudokuno.tip.large");

        val displayName: String
            get() = when (this) {
                SMALL -> L("Petit café")
                MEDIUM -> L("Grand café")
                LARGE -> L("Café et croissant")
            }

        companion object { fun of(id: String) = entries.firstOrNull { it.id == id } }
    }

    enum class Status { IDLE, PURCHASING, THANKED, PENDING, FAILED }

    private val store = StoreLoad<ProductDetails>()
    val products get() = store.items
    /** Premier chargement ou nouvel essai en cours. */
    val waiting get() = store.loading || (!store.loaded && !store.failed)
    var status by mutableStateOf(Status.IDLE)
    var purchasingId by mutableStateOf<String?>(null); private set

    private val prefs = context.getSharedPreferences("tips", Context.MODE_PRIVATE)
    var tipCount by mutableIntStateOf(prefs.getInt("tipCount", 0)); private set

    private val client = BillingClient.newBuilder(context)
        .setListener(this)
        .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
        .enableAutoServiceReconnection()
        .build()

    /** Au démarrage, à l'ouverture des Réglages et sur « Réessayer » : ne fait rien si les dons sont déjà là. */
    fun load() {
        if (!store.begin()) return
        if (client.isReady) { query(); return }
        client.startConnection(object : BillingClientStateListener {
            override fun onBillingSetupFinished(result: BillingResult) {
                if (result.responseCode == BillingClient.BillingResponseCode.OK) {
                    query()
                    finishPending()
                } else {
                    store.fail()
                }
            }
            override fun onBillingServiceDisconnected() = store.fail()
        })
    }

    /** Fin de vie du modèle : ferme la connexion à Google Play. */
    fun close() = client.endConnection()

    private fun query() {
        val params = QueryProductDetailsParams.newBuilder().setProductList(
            Tip.entries.map {
                QueryProductDetailsParams.Product.newBuilder().setProductId(it.id).setProductType(BillingClient.ProductType.INAPP).build()
            }
        ).build()
        client.queryProductDetailsAsync(params) { r, result ->
            if (r.responseCode == BillingClient.BillingResponseCode.OK) store.succeed(result.productDetailsList.sortedBy { priceMicros(it) })
            else store.fail()
        }
    }

    fun buy(activity: Activity, product: ProductDetails) {
        purchasingId = product.productId
        status = Status.PURCHASING
        val params = BillingFlowParams.newBuilder().setProductDetailsParamsList(
            listOf(BillingFlowParams.ProductDetailsParams.newBuilder().setProductDetails(product).build())
        ).build()
        val r = client.launchBillingFlow(activity, params)
        if (r.responseCode != BillingClient.BillingResponseCode.OK) { status = Status.FAILED; purchasingId = null }
    }

    override fun onPurchasesUpdated(result: BillingResult, purchases: MutableList<Purchase>?) {
        purchasingId = null
        when (result.responseCode) {
            BillingClient.BillingResponseCode.OK -> purchases.orEmpty().forEach { handle(it, thank = true) }
            BillingClient.BillingResponseCode.USER_CANCELED -> status = Status.IDLE
            else -> status = Status.FAILED
        }
    }

    private fun handle(p: Purchase, thank: Boolean) {
        when (p.purchaseState) {
            Purchase.PurchaseState.PURCHASED -> {
                client.consumeAsync(ConsumeParams.newBuilder().setPurchaseToken(p.purchaseToken).build()) { r, _ ->
                    if (r.responseCode == BillingClient.BillingResponseCode.OK) {
                        tipCount += 1
                        prefs.edit().putInt("tipCount", tipCount).apply()
                        if (thank) status = Status.THANKED
                    }
                }
            }
            Purchase.PurchaseState.PENDING -> if (thank) status = Status.PENDING
            else -> {}
        }
    }

    /** Dons validés plus tard (paiement en attente) : à consommer au démarrage. */
    private fun finishPending() {
        client.queryPurchasesAsync(QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.INAPP).build()) { _, list ->
            list.forEach { handle(it, thank = false) }
        }
    }

    companion object {
        fun priceMicros(p: ProductDetails): Long = p.oneTimePurchaseOfferDetailsList?.firstOrNull()?.priceAmountMicros ?: 0L
        fun formattedPrice(p: ProductDetails): String = p.oneTimePurchaseOfferDetailsList?.firstOrNull()?.formattedPrice ?: ""
    }
}
