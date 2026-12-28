import SwiftUI

// MARK: - S13, S14, S15 Auction House

public struct AuctionHouseView: View {
    @EnvironmentObject private var store: GameStore

    @State private var activeTab: String = "Browse"
    @State private var showSearchModal: Bool = false
    @State private var showSellSheet: Bool = false
    @State private var selectedListing: AuctionListing?

    // Search Filters
    @State private var searchQuery: String = ""
    @State private var filterPos: PlayerPosition?
    @State private var filterTier: MMCardTier?
    @State private var minOvrText: String = ""
    @State private var maxBinText: String = ""

    public init() {}

    public var body: some View {
        let filteredListings = store.auctionListings.filter { lot in
            switch activeTab {
            case "Browse":
                guard lot.status == .active else { return false }
                if !searchQuery.isEmpty && !lot.itemName.localizedCaseInsensitiveContains(searchQuery) { return false }
                if let pos = filterPos, lot.itemPosition != pos { return false }
                if let tier = filterTier, lot.itemTier != tier { return false }
                if let minOvr = Int(minOvrText), lot.itemOvr < minOvr { return false }
                if let maxBin = Int(maxBinText), lot.buyNowPrice > maxBin { return false }
                return true
            case "My Auctions":
                return lot.sellerId == "local-player"
            case "My Bids":
                return lot.highestBidderId == "local-player"
            default:
                return true
            }
        }

        VStack(spacing: 0) {
            // Sub-bar matching S13-auction-house.png
            HStack(spacing: 16) {
                ForEach(["Browse", "My Auctions", "My Bids"], id: \.self) { t in
                    Button { activeTab = t } label: {
                        HStack(spacing: 5) {
                            Rectangle()
                                .fill(activeTab == t ? MMTheme.Colors.accentText : MMTheme.Colors.textMuted)
                                .frame(width: 6, height: 6)
                            Text(t.uppercased())
                                .font(MMTheme.Typography.condensed(12, weight: .bold))
                                .foregroundStyle(activeTab == t ? MMTheme.Colors.accentText : MMTheme.Colors.textMuted)
                        }
                    }
                }
                Spacer()
                MMButton("Search", variant: .metallic(underline: MMTheme.Colors.accentText)) {
                    showSearchModal = true
                }
                MMButton("Sell", variant: .metallic(underline: MMTheme.Colors.accentText)) {
                    showSellSheet = true
                }
                Button {
                    store.refreshBotAuctionMarket()
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.bg)
                        .frame(width: 30, height: 30)
                        .background(MMTheme.Colors.text)
                        .clipShape(RoundedRectangle(cornerRadius: 2))
                }
            }
            .padding(.horizontal, 14)
            .frame(height: MMTheme.Layout.subNavHeight)
            .background(MMTheme.Colors.surface)

            // Horizontal Scrollable Card Strip over Stadium Turf
            ZStack {
                LinearGradient(colors: [MMTheme.Colors.bg, MMTheme.Colors.turf.opacity(0.6)], startPoint: .top, endPoint: .bottom)

                if filteredListings.isEmpty {
                    Text("No auctions match your current filters.")
                        .font(MMTheme.Typography.condensed(14, weight: .bold))
                        .foregroundStyle(MMTheme.Colors.textMuted)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(filteredListings) { lot in
                                Button { selectedListing = lot } label: {
                                    VStack(spacing: 6) {
                                        if let tplId = lot.playerTemplateId {
                                            let tpl = SeedTeamsAndPlayers.template(tplId)
                                            MMPlayerCard(firstName: tpl.firstName, lastName: tpl.lastName, position: tpl.position.rawValue, ovr: tpl.baseOvr, tier: tpl.tier)
                                        }
                                        // Timer / Sold + Prices
                                        VStack(spacing: 3) {
                                            if lot.status == .sold {
                                                Text("✓ ITEM SOLD")
                                                    .font(MMTheme.Typography.condensed(11, weight: .heavy))
                                                    .foregroundStyle(MMTheme.Colors.successText)
                                            } else if lot.status == .expired {
                                                Text("EXPIRED")
                                                    .font(MMTheme.Typography.condensed(11, weight: .bold))
                                                    .foregroundStyle(MMTheme.Colors.dangerText)
                                            } else {
                                                Text(timeRemainingString(lot.expiresAt))
                                                    .font(MMTheme.Typography.mono(12, weight: .bold))
                                                    .foregroundStyle(MMTheme.Colors.successText)
                                            }

                                            priceRow("Start Price", lot.startPrice)
                                            priceRow("Current Bid", lot.currentBid ?? 0)
                                            priceRow("Buy Now", lot.buyNowPrice, highlight: true)
                                        }
                                        .frame(width: 118)
                                    }
                                    .padding(8)
                                    .background(MMTheme.Colors.surface.opacity(0.94))
                                    .overlay(RoundedRectangle(cornerRadius: 2).stroke(MMTheme.Colors.border, lineWidth: 1))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(16)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .sheet(isPresented: $showSearchModal) {
            searchFilterSheet
        }
        .sheet(isPresented: $showSellSheet) {
            SellPickerSheet()
                .environmentObject(store)
        }
        .sheet(item: $selectedListing) { lot in
            AuctionDetailModal(listing: lot)
                .environmentObject(store)
        }
    }

    private func priceRow(_ label: String, _ val: Int, highlight: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(MMTheme.Typography.condensed(9, weight: .medium))
                .foregroundStyle(MMTheme.Colors.textMuted)
            Spacer()
            Text(val.formatted())
                .font(MMTheme.Typography.mono(10, weight: .bold))
                .foregroundStyle(highlight ? MMTheme.Colors.warningText : MMTheme.Colors.text)
        }
    }

    private func timeRemainingString(_ date: Date) -> String {
        let secs = max(0, Int(date.timeIntervalSinceNow))
        return String(format: "%02d:%02d:%02d", secs / 3600, (secs % 3600) / 60, secs % 60)
    }

    private var searchFilterSheet: some View {
        VStack(spacing: 12) {
            Text("AUCTION SEARCH FILTERS")
                .font(MMTheme.Typography.condensed(18, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)
            HStack(spacing: 12) {
                TextField("Player Name", text: $searchQuery)
                    .textFieldStyle(.roundedBorder)
                TextField("Min OVR (e.g. 90)", text: $minOvrText)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.numberPad)
                TextField("Max Buy Now", text: $maxBinText)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.numberPad)
            }
            HStack(spacing: 8) {
                MMButton("Reset", variant: .ghost) {
                    searchQuery = ""; filterPos = nil; filterTier = nil; minOvrText = ""; maxBinText = ""
                }
                MMButton("Apply Search", variant: .primary) {
                    showSearchModal = false
                }
            }
        }
        .padding(20)
        .background(MMTheme.Colors.surfaceRaised)
    }
}

// MARK: - S14 Bid / Buy Now / Claim Modal

private struct AuctionDetailModal: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    let listing: AuctionListing
    @State private var bidAmountText: String = ""

    var body: some View {
        let minNextBid = max(listing.startPrice, (listing.currentBid ?? 0) + 100)
        VStack(spacing: 14) {
            Text(listing.itemName.uppercased())
                .font(MMTheme.Typography.condensed(20, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)
            Text("\(listing.itemOvr) OVR \(listing.itemPosition?.rawValue ?? "") · \(listing.itemTeamAbbr)")
                .font(MMTheme.Typography.mono(11, weight: .bold))
                .foregroundStyle(MMTheme.Colors.accentText)

            if listing.status == .active && listing.sellerId != "local-player" {
                HStack(spacing: 12) {
                    TextField("Bid (\(minNextBid)+)", text: $bidAmountText)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.numberPad)
                        .frame(width: 150)
                    MMButton("Place Bid", variant: .primary) {
                        let amt = Int(bidAmountText) ?? minNextBid
                        if store.bidOnAuction(listing.id, amount: amt) { dismiss() }
                    }
                    MMButton("Buy Now (\(listing.buyNowPrice.formatted()))", variant: .success, isDisabled: store.profile.coins < listing.buyNowPrice) {
                        if store.buyNowAuction(listing.id) { dismiss() }
                    }
                }
            } else if listing.sellerId == "local-player" && listing.status != .active && !listing.sellerClaimed {
                let net = Int(Double(listing.currentBid ?? 0) * 0.90)
                MMButton(listing.status == .sold ? "Claim \(net.formatted()) Coins (Net 10% Tax)" : "Return Unsold Item", variant: .success) {
                    store.claimAuction(listing.id)
                    dismiss()
                }
            } else {
                Text("Status: \(listing.status.rawValue.uppercased())")
                    .font(MMTheme.Typography.mono(12, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.textMuted)
            }

            Button("Close") { dismiss() }
                .foregroundStyle(MMTheme.Colors.textMuted)
        }
        .padding(22)
        .background(MMTheme.Colors.surfaceRaised)
        .onAppear { bidAmountText = "\(minNextBid)" }
    }
}

// MARK: - S15 Sell Picker & Post Auction Sheet (10% Tax Calculator)

private struct SellPickerSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @State private var selectedPlayer: PlayerInstance?

    var body: some View {
        let sellable = store.playerInstances.filter {
            $0.status == .bench && SeedTeamsAndPlayers.template($0.templateId).isAuctionable
        }

        VStack(spacing: 12) {
            HStack {
                Text("SELECT BENCH ITEM TO POST")
                    .font(MMTheme.Typography.condensed(18, weight: .heavy))
                    .foregroundStyle(MMTheme.Colors.text)
                Spacer()
                Button("Close") { dismiss() }
            }
            if sellable.isEmpty {
                Text("No auctionable bench players available. Non-auctionable Masters/Starters cannot be listed.")
                    .font(MMTheme.Typography.condensed(13))
                    .foregroundStyle(MMTheme.Colors.textMuted)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(sellable) { inst in
                            let tpl = SeedTeamsAndPlayers.template(inst.templateId)
                            Button { selectedPlayer = inst } label: {
                                MMPlayerCard(firstName: tpl.firstName, lastName: tpl.lastName, position: tpl.position.rawValue, ovr: tpl.baseOvr, tier: tpl.tier)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
        .padding(18)
        .background(MMTheme.Colors.surfaceRaised)
        .sheet(item: $selectedPlayer) { inst in
            PostAuctionSheet(playerInstance: inst) {
                selectedPlayer = nil
                dismiss()
            }
            .environmentObject(store)
        }
    }
}

public struct PostAuctionSheet: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    let playerInstance: PlayerInstance
    let onPosted: () -> Void

    @State private var startPriceText: String = "5000"
    @State private var binPriceText: String = "10000"
    @State private var durationHours: Int = 4
    @State private var validationError: String?

    public var body: some View {
        let tpl = SeedTeamsAndPlayers.template(playerInstance.templateId)
        let binVal = Int(binPriceText) ?? 0
        let netAfterTax = Int(Double(binVal) * 0.90)

        VStack(spacing: 12) {
            Text("POST AUCTION: \(tpl.fullName.uppercased())")
                .font(MMTheme.Typography.condensed(18, weight: .heavy))
                .foregroundStyle(MMTheme.Colors.text)

            HStack(spacing: 12) {
                TextField("Start Price", text: $startPriceText)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.numberPad)
                TextField("Buy Now Price", text: $binPriceText)
                    .textFieldStyle(.roundedBorder)
                    .keyboardType(.numberPad)
                Picker("Duration", selection: $durationHours) {
                    Text("4h").tag(4)
                    Text("8h").tag(8)
                    Text("12h").tag(12)
                    Text("24h").tag(24)
                }
                .pickerStyle(.segmented)
            }

            Text("10% Market Tax applies on sale · Net BIN Payout: \(netAfterTax.formatted()) Coins")
                .font(MMTheme.Typography.mono(10, weight: .bold))
                .foregroundStyle(MMTheme.Colors.warningText)

            if let err = validationError {
                Text(err)
                    .font(MMTheme.Typography.mono(10, weight: .bold))
                    .foregroundStyle(MMTheme.Colors.dangerText)
            }

            HStack(spacing: 12) {
                MMButton("Cancel", variant: .ghost) { dismiss() }
                MMButton("Post Listing", variant: .success) {
                    let s = Int(startPriceText) ?? 0
                    let b = Int(binPriceText) ?? 0
                    guard tpl.isAuctionable else { validationError = "Item is non-auctionable."; return }
                    guard s >= 100 && b > s else { validationError = "Buy Now must exceed Start Price (min 100)."; return }
                    if store.postAuction(playerId: playerInstance.id, startPrice: s, buyNowPrice: b, durationHours: durationHours) {
                        onPosted()
                    }
                }
            }
        }
        .padding(20)
        .background(MMTheme.Colors.surfaceRaised)
    }
}
