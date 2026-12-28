import SwiftUI

// MARK: - S13–S15 Auction House

public struct AuctionHouseView: View {
    @EnvironmentObject private var store: GameStore
    @State private var tab = "Browse"
    @State private var showSearchSheet = false
    @State private var showSellSheet = false
    @State private var queryName = ""
    @State private var minOvrFilter = 60
    @State private var maxBuyNowFilter = 1_000_000
    @State private var tierFilter: MMCardTier?

    public init() {}

    private var visibleListings: [AuctionListing] {
        store.auctionListings.filter { lot in
            if tab == "My Auctions" {
                return lot.sellerId == "local-player"
            }
            if tab == "My Bids" {
                return lot.highestBidderId == "local-player"
            }
            guard lot.status == .active else { return false }
            if !queryName.isEmpty && !lot.itemName.localizedCaseInsensitiveContains(queryName) { return false }
            if lot.itemOvr < minOvrFilter { return false }
            if lot.buyNowPrice > maxBuyNowFilter { return false }
            if let tierFilter, lot.itemTier != tierFilter { return false }
            return true
        }
    }

    public var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                ForEach(["Browse", "My Auctions", "My Bids"], id: \.self) { t in
                    MMButton(t, variant: tab == t ? .primary : .metallic(underline: nil)) { tab = t }
                }
                Spacer()
                MMButton("SEARCH", variant: .lightFramed(underline: MMTheme.Colors.accent)) {
                    showSearchSheet = true
                }
                MMButton("SELL PLAYER", variant: .success) { showSellSheet = true }
                MMButton("REFRESH", variant: .metallic(underline: nil)) {
                    store.refreshBotAuctionMarket()
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            .background(MMTheme.Colors.surface)
            .overlay(alignment: .bottom) { Rectangle().fill(MMTheme.Colors.border).frame(height: 1) }

            if visibleListings.isEmpty {
                Spacer()
                Text("No matching auction lots. Tap Refresh or clear Search filters.")
                    .font(MMTheme.Typography.condensed(14, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                Spacer()
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(visibleListings) { lot in
                            auctionLotCard(lot)
                        }
                    }
                    .padding(14)
                }
            }
        }
        .sheet(isPresented: $showSearchSheet) {
            auctionSearchModal
        }
        .sheet(isPresented: $showSellSheet) {
            sellItemModal
        }
    }

    private func auctionLotCard(_ lot: AuctionListing) -> some View {
        let tpl = lot.playerTemplateId.map { SeedTeamsAndPlayers.template($0) }
        let isSeller = lot.sellerId == "local-player"
        let nextBid = max(lot.startPrice, (lot.currentBid ?? 0) + 250)

        return VStack(spacing: 8) {
            // LED Countdown & Status Header
            HStack {
                Text(lot.status == .sold ? "✓ ITEM SOLD" : (lot.status == .expired ? "EXPIRED" : timeRemainingText(lot.expiresAt)))
                    .font(MMTheme.Typography.mono(10, weight: .bold))
                    .foregroundStyle(lot.status == .sold ? MMTheme.Colors.successText : (lot.status == .expired ? MMTheme.Colors.dangerText : MMTheme.Colors.successText))
                Spacer()
                if lot.highestBidderId == "local-player" {
                    Text("WINNING")
                        .font(MMTheme.Typography.mono(8.5, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.onSuccess)
                        .padding(.horizontal, 4)
                        .background(MMTheme.Colors.success)
                }
            }

            if let tpl {
                MMPlayerCard(template: tpl, showHighUpgrade: store.isUpgradeOverLineup(tpl))
            }

            VStack(spacing: 3) {
                HStack {
                    Text("CUR BID:")
                        .font(MMTheme.Typography.condensed(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    Spacer()
                    Text((lot.currentBid ?? lot.startPrice).formatted())
                        .font(MMTheme.Typography.mono(11, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.warningText)
                }
                HStack {
                    Text("BUY NOW:")
                        .font(MMTheme.Typography.condensed(10, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                    Spacer()
                    Text(lot.buyNowPrice.formatted())
                        .font(MMTheme.Typography.mono(11, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.text)
                }
            }

            if lot.status == .active && !isSeller {
                HStack(spacing: 6) {
                    MMButton("BID \(nextBid.formatted())", variant: .primary, isDisabled: nextBid >= lot.buyNowPrice || store.profile.coins < nextBid) {
                        _ = store.bidOnAuction(lot.id, amount: nextBid)
                    }
                    MMButton("BUY", variant: .success, isDisabled: store.profile.coins < lot.buyNowPrice) {
                        _ = store.buyNowAuction(lot.id)
                    }
                }
            } else if isSeller && lot.status != .active && !lot.sellerClaimed {
                MMButton("CLAIM COINS", variant: .success) {
                    store.claimAuction(lot.id)
                }
            } else if lot.highestBidderId == "local-player" && lot.status == .sold && !lot.winnerClaimed {
                MMButton("CLAIM PLAYER", variant: .success) {
                    store.claimAuction(lot.id)
                }
            } else {
                Text(isSeller ? "YOUR LISTING" : lot.sellerName.uppercased())
                    .font(MMTheme.Typography.mono(9, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.textMuted)
            }
        }
        .padding(10)
        .frame(width: 196, height: 248)
        .background(MMTheme.Colors.surfaceRaised)
        .overlay(Rectangle().stroke(lot.status == .sold ? MMTheme.Colors.successText : MMTheme.Colors.border, lineWidth: 1.5))
    }

    private func timeRemainingText(_ date: Date) -> String {
        let secs = max(0, Int(date.timeIntervalSinceNow))
        let h = secs / 3600
        let m = (secs % 3600) / 60
        return h > 0 ? "\(h)h \(m)m" : "\(m)m \(secs % 60)s"
    }

    // S13 Dark-Styled SEARCH Filter Modal
    private var auctionSearchModal: some View {
        VStack(spacing: 12) {
            Text("SEARCH AUCTION HOUSE")
                .font(MMTheme.Typography.condensed(18, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)

            HStack(spacing: 10) {
                ZStack(alignment: .leading) {
                    if queryName.isEmpty {
                        Text("Player name (e.g. Mahomes, Vick)...")
                            .font(MMTheme.Typography.condensed(12, weight: .medium))
                            .foregroundStyle(MMTheme.Colors.textMuted)
                            .padding(.horizontal, 10)
                    }
                    TextField("", text: $queryName)
                        .font(MMTheme.Typography.condensed(13, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.text)
                        .padding(.horizontal, 10)
                        .frame(height: 36)
                }
                .background(MMTheme.Colors.bg)
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))

                Stepper("Min OVR: \(minOvrFilter)", value: $minOvrFilter, in: 60...99, step: 2)
                    .font(MMTheme.Typography.mono(11, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.text)
            }

            HStack(spacing: 6) {
                MMButton("ANY TIER", variant: tierFilter == nil ? .primary : .metallic(underline: nil)) { tierFilter = nil }
                ForEach(MMCardTier.allCases, id: \.self) { t in
                    MMButton(t.rawValue.uppercased(), variant: tierFilter == t ? .primary : .metallic(underline: nil)) { tierFilter = t }
                }
            }

            HStack(spacing: 10) {
                MMButton("RESET", variant: .danger) {
                    queryName = ""
                    minOvrFilter = 60
                    maxBuyNowFilter = 1_000_000
                    tierFilter = nil
                }
                MMButton("APPLY SEARCH", variant: .success) { showSearchSheet = false }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MMTheme.Colors.surface)
    }

    // S14 Dark-Styled SELL Item Modal
    private var sellItemModal: some View {
        SellAuctionSheet { showSellSheet = false }
            .environmentObject(store)
    }
}

private struct SellAuctionSheet: View {
    @EnvironmentObject private var store: GameStore
    let onClose: () -> Void

    @State private var selectedId: UUID?
    @State private var startPriceStr = "1500"
    @State private var buyNowStr = "3500"
    @State private var durationHours = 4

    private var auctionables: [PlayerInstance] {
        store.playerInstances.filter { inst in
            inst.status == .bench && SeedTeamsAndPlayers.template(inst.templateId).isAuctionable
        }
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("SELL ON AUCTION HOUSE (10% TAX)")
                    .font(MMTheme.Typography.condensed(18, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Spacer()
                MMButton("CLOSE", variant: .metallic(underline: nil)) { onClose() }
            }

            if auctionables.isEmpty {
                Spacer()
                Text("No auctionable bench players available. Open packs or unequip bench items.")
                    .font(MMTheme.Typography.condensed(13, weight: .medium))
                    .foregroundStyle(MMTheme.Colors.textMuted)
                Spacer()
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(auctionables) { inst in
                            let tpl = SeedTeamsAndPlayers.template(inst.templateId)
                            MMPlayerCard(template: tpl)
                                .overlay(RoundedRectangle(cornerRadius: 2).stroke(selectedId == inst.id ? MMTheme.Colors.warningText : .clear, lineWidth: 2.5))
                                .onTapGesture { selectedId = inst.id }
                        }
                    }
                }

                HStack(spacing: 12) {
                    darkField("Start Bid", text: $startPriceStr)
                    darkField("Buy Now", text: $buyNowStr)
                    ForEach([4, 12, 24], id: \.self) { hrs in
                        MMButton("\(hrs)H", variant: durationHours == hrs ? .primary : .metallic(underline: nil)) {
                            durationHours = hrs
                        }
                    }
                    let bin = Int(buyNowStr) ?? 0
                    MMButton("POST (NET \(Int(Double(bin) * 0.9).formatted()))", variant: .success, isDisabled: selectedId == nil) {
                        guard let pid = selectedId,
                              let s = Int(startPriceStr),
                              let b = Int(buyNowStr) else { return }
                        if store.postAuction(playerId: pid, startPrice: s, buyNowPrice: b, durationHours: durationHours) {
                            onClose()
                        }
                    }
                }
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(MMTheme.Colors.surface)
    }

    private func darkField(_ title: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(MMTheme.Typography.condensed(9, weight: .bold))
                .foregroundStyle(MMTheme.Colors.textMuted)
            TextField("", text: text)
                .font(MMTheme.Typography.mono(12, weight: .bold))
                .foregroundStyle(MMTheme.Colors.text)
                .padding(.horizontal, 8)
                .frame(width: 96, height: 32)
                .background(MMTheme.Colors.bg)
                .overlay(Rectangle().stroke(MMTheme.Colors.border, lineWidth: 1))
        }
    }
}
