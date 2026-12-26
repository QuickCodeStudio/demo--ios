import SwiftUI

/// Portal target content: identity portal-menus + generated/DBML resource pages.
enum AppShellContent {
    static let loadsRemoteMenus = true
    static let combinesApplications = false
    static let guestApplication = ""
    static let groupApplications: [String: String] = [:]
    static var menuPages: [ShellPage] { [] }

    static var homePage: ShellPage {
        ShellPage(
            id: "home",
            title: "Dashboard",
            symbol: "rectangle.3.group.fill",
            group: "Overview",
            route: .home
        )
    }

    @ViewBuilder
    static func homeDashboard(pages: [ShellPage], open: @escaping (ShellPage) -> Void) -> some View {
        PortalDashboardView(pages: pages, open: open)
    }

    @ViewBuilder
    static func resourcePage(module: String, model: String, title: String) -> some View {
        // IosMobileGenerator rewrites ResourceListView → portalPage(...) when PortalPageMap exists.
        portalPage(module: module, model: model, title: title)
    }

    @ViewBuilder
    static func routedPage(_ route: QcScreenRoute) -> some View {
        switch route.name {
        case "EmailModuleBlackListDetail":
            EmailModuleBlackListDetailView(keys: route.keys)
        case "EmailModuleCampaignDetail":
            EmailModuleCampaignDetailView(keys: route.keys)
        case "EmailModuleMessageDetail":
            EmailModuleMessageDetailView(keys: route.keys)
        case "EmailModuleMessageLogDetail":
            EmailModuleMessageLogDetailView(keys: route.keys)
        case "EmailModuleMessageQueueDetail":
            EmailModuleMessageQueueDetailView(keys: route.keys)
        case "EmailModuleMessageTemplateDetail":
            EmailModuleMessageTemplateDetailView(keys: route.keys)
        case "EmailModuleMessageTemplateTranslationDetail":
            EmailModuleMessageTemplateTranslationDetailView(keys: route.keys)
        case "EmailModuleOtpMessageDetail":
            EmailModuleOtpMessageDetailView(keys: route.keys)
        case "EmailModuleOtpMessageLogDetail":
            EmailModuleOtpMessageLogDetailView(keys: route.keys)
        case "EmailModuleOtpMessageQueueDetail":
            EmailModuleOtpMessageQueueDetailView(keys: route.keys)
        case "EmailModuleSenderDetail":
            EmailModuleSenderDetailView(keys: route.keys)
        case "EmailModuleSenderUsageDetail":
            EmailModuleSenderUsageDetailView(keys: route.keys)
        case "EmailModuleAuditLogDetail":
            EmailModuleAuditLogDetailView(keys: route.keys)
        case "FinanceSettlementModuleCommissionEntryDetail":
            FinanceSettlementModuleCommissionEntryDetailView(keys: route.keys)
        case "FinanceSettlementModuleCommissionModelDetail":
            FinanceSettlementModuleCommissionModelDetailView(keys: route.keys)
        case "FinanceSettlementModuleCommissionRuleDetail":
            FinanceSettlementModuleCommissionRuleDetailView(keys: route.keys)
        case "FinanceSettlementModuleFinancialAdjustmentDetail":
            FinanceSettlementModuleFinancialAdjustmentDetailView(keys: route.keys)
        case "FinanceSettlementModulePayoutLineItemDetail":
            FinanceSettlementModulePayoutLineItemDetailView(keys: route.keys)
        case "FinanceSettlementModulePayoutPeriodDetail":
            FinanceSettlementModulePayoutPeriodDetailView(keys: route.keys)
        case "FinanceSettlementModulePayoutReportDetail":
            FinanceSettlementModulePayoutReportDetailView(keys: route.keys)
        case "FinanceSettlementModuleSellerPayoutDetail":
            FinanceSettlementModuleSellerPayoutDetailView(keys: route.keys)
        case "FinanceSettlementModuleTransactionLedgerDetail":
            FinanceSettlementModuleTransactionLedgerDetailView(keys: route.keys)
        case "FinanceSettlementModuleAuditLogDetail":
            FinanceSettlementModuleAuditLogDetailView(keys: route.keys)
        case "IdentityModuleApiKeyDetail":
            IdentityModuleApiKeyDetailView(keys: route.keys)
        case "IdentityModuleApiKeyUsageLogDetail":
            IdentityModuleApiKeyUsageLogDetailView(keys: route.keys)
        case "IdentityModuleApiMethodAccessGrantDetail":
            IdentityModuleApiMethodAccessGrantDetailView(keys: route.keys)
        case "IdentityModuleApiMethodDefinitionDetail":
            IdentityModuleApiMethodDefinitionDetailView(keys: route.keys)
        case "IdentityModuleAspNetRoleDetail":
            IdentityModuleAspNetRoleDetailView(keys: route.keys)
        case "IdentityModuleAspNetRoleClaimDetail":
            IdentityModuleAspNetRoleClaimDetailView(keys: route.keys)
        case "IdentityModuleAspNetUserDetail":
            IdentityModuleAspNetUserDetailView(keys: route.keys)
        case "IdentityModuleAspNetUserClaimDetail":
            IdentityModuleAspNetUserClaimDetailView(keys: route.keys)
        case "IdentityModuleAspNetUserLoginDetail":
            IdentityModuleAspNetUserLoginDetailView(keys: route.keys)
        case "IdentityModuleAspNetUserRoleDetail":
            IdentityModuleAspNetUserRoleDetailView(keys: route.keys)
        case "IdentityModuleAspNetUserTokenDetail":
            IdentityModuleAspNetUserTokenDetailView(keys: route.keys)
        case "IdentityModuleColumnTypeDetail":
            IdentityModuleColumnTypeDetailView(keys: route.keys)
        case "IdentityModuleEndpointWorkflowDetail":
            IdentityModuleEndpointWorkflowDetailView(keys: route.keys)
        case "IdentityModuleKafkaEventDetail":
            IdentityModuleKafkaEventDetailView(keys: route.keys)
        case "IdentityModuleModelDetail":
            IdentityModuleModelDetailView(keys: route.keys)
        case "IdentityModuleModuleDetail":
            IdentityModuleModuleDetailView(keys: route.keys)
        case "IdentityModulePermissionGroupDetail":
            IdentityModulePermissionGroupDetailView(keys: route.keys)
        case "IdentityModulePortalMenuDetail":
            IdentityModulePortalMenuDetailView(keys: route.keys)
        case "IdentityModulePortalPageAccessGrantDetail":
            IdentityModulePortalPageAccessGrantDetailView(keys: route.keys)
        case "IdentityModulePortalPageDefinitionDetail":
            IdentityModulePortalPageDefinitionDetailView(keys: route.keys)
        case "IdentityModuleRefreshTokenDetail":
            IdentityModuleRefreshTokenDetailView(keys: route.keys)
        case "IdentityModuleTableComboboxSettingDetail":
            IdentityModuleTableComboboxSettingDetailView(keys: route.keys)
        case "IdentityModuleTopicWorkflowDetail":
            IdentityModuleTopicWorkflowDetailView(keys: route.keys)
        case "IdentityModuleUserPermissionGroupDetail":
            IdentityModuleUserPermissionGroupDetailView(keys: route.keys)
        case "IdentityModuleAuditLogDetail":
            IdentityModuleAuditLogDetailView(keys: route.keys)
        case "OrderManagementModuleOrderDetail":
            OrderManagementModuleOrderDetailView(keys: route.keys)
        case "OrderManagementModuleOrderItemDetail":
            OrderManagementModuleOrderItemDetailView(keys: route.keys)
        case "OrderManagementModuleOrderStatusHistoryDetail":
            OrderManagementModuleOrderStatusHistoryDetailView(keys: route.keys)
        case "OrderManagementModuleOrderStatusManagerDetail":
            OrderManagementModuleOrderStatusManagerDetailView(keys: route.keys)
        case "OrderManagementModuleReturnRequestDetail":
            OrderManagementModuleReturnRequestDetailView(keys: route.keys)
        case "OrderManagementModuleShipmentDetail":
            OrderManagementModuleShipmentDetailView(keys: route.keys)
        case "OrderManagementModuleShippingMethodDetail":
            OrderManagementModuleShippingMethodDetailView(keys: route.keys)
        case "OrderManagementModuleAuditLogDetail":
            OrderManagementModuleAuditLogDetailView(keys: route.keys)
        case "PricingEngineModuleCampaignApplicabilityDetail":
            PricingEngineModuleCampaignApplicabilityDetailView(keys: route.keys)
        case "PricingEngineModuleCategoryCommissionOverrideDetail":
            PricingEngineModuleCategoryCommissionOverrideDetailView(keys: route.keys)
        case "PricingEngineModuleCommissionModelDetail":
            PricingEngineModuleCommissionModelDetailView(keys: route.keys)
        case "PricingEngineModuleCommissionRuleDetail":
            PricingEngineModuleCommissionRuleDetailView(keys: route.keys)
        case "PricingEngineModulePromotionalCampaignDetail":
            PricingEngineModulePromotionalCampaignDetailView(keys: route.keys)
        case "PricingEngineModuleSellerCommissionAssignmentDetail":
            PricingEngineModuleSellerCommissionAssignmentDetailView(keys: route.keys)
        case "PricingEngineModuleAuditLogDetail":
            PricingEngineModuleAuditLogDetailView(keys: route.keys)
        case "ProductCatalogModuleAttributeDefinitionDetail":
            ProductCatalogModuleAttributeDefinitionDetailView(keys: route.keys)
        case "ProductCatalogModuleAttributeValueDetail":
            ProductCatalogModuleAttributeValueDetailView(keys: route.keys)
        case "ProductCatalogModuleBrandDetail":
            ProductCatalogModuleBrandDetailView(keys: route.keys)
        case "ProductCatalogModuleCategoryDetail":
            ProductCatalogModuleCategoryDetailView(keys: route.keys)
        case "ProductCatalogModuleProductDetail":
            ProductCatalogModuleProductDetailView(keys: route.keys)
        case "ProductCatalogModuleProductCategoryDetail":
            ProductCatalogModuleProductCategoryDetailView(keys: route.keys)
        case "ProductCatalogModuleProductVariantDetail":
            ProductCatalogModuleProductVariantDetailView(keys: route.keys)
        case "ProductCatalogModuleProductVariantAttributeDetail":
            ProductCatalogModuleProductVariantAttributeDetailView(keys: route.keys)
        case "ProductCatalogModuleAuditLogDetail":
            ProductCatalogModuleAuditLogDetailView(keys: route.keys)
        case "SellerManagementModuleSellerDetail":
            SellerManagementModuleSellerDetailView(keys: route.keys)
        case "SellerManagementModuleSellerBankAccountDetail":
            SellerManagementModuleSellerBankAccountDetailView(keys: route.keys)
        case "SellerManagementModuleSellerDocumentDetail":
            SellerManagementModuleSellerDocumentDetailView(keys: route.keys)
        case "SellerManagementModuleSellerPerformanceReviewDetail":
            SellerManagementModuleSellerPerformanceReviewDetailView(keys: route.keys)
        case "SellerManagementModuleSellerTierDetail":
            SellerManagementModuleSellerTierDetailView(keys: route.keys)
        case "SellerManagementModuleStoreDetail":
            SellerManagementModuleStoreDetailView(keys: route.keys)
        case "SellerManagementModuleAuditLogDetail":
            SellerManagementModuleAuditLogDetailView(keys: route.keys)
        case "SmsModuleBlackListDetail":
            SmsModuleBlackListDetailView(keys: route.keys)
        case "SmsModuleCampaignDetail":
            SmsModuleCampaignDetailView(keys: route.keys)
        case "SmsModuleMessageDetail":
            SmsModuleMessageDetailView(keys: route.keys)
        case "SmsModuleMessageLogDetail":
            SmsModuleMessageLogDetailView(keys: route.keys)
        case "SmsModuleMessageQueueDetail":
            SmsModuleMessageQueueDetailView(keys: route.keys)
        case "SmsModuleMessageTemplateDetail":
            SmsModuleMessageTemplateDetailView(keys: route.keys)
        case "SmsModuleMessageTemplateTranslationDetail":
            SmsModuleMessageTemplateTranslationDetailView(keys: route.keys)
        case "SmsModuleOtpMessageDetail":
            SmsModuleOtpMessageDetailView(keys: route.keys)
        case "SmsModuleOtpMessageLogDetail":
            SmsModuleOtpMessageLogDetailView(keys: route.keys)
        case "SmsModuleOtpMessageQueueDetail":
            SmsModuleOtpMessageQueueDetailView(keys: route.keys)
        case "SmsModuleSenderDetail":
            SmsModuleSenderDetailView(keys: route.keys)
        case "SmsModuleSenderUsageDetail":
            SmsModuleSenderUsageDetailView(keys: route.keys)
        case "SmsModuleAuditLogDetail":
            SmsModuleAuditLogDetailView(keys: route.keys)
        default:
            ContentUnavailableView("Screen unavailable", systemImage: "rectangle.dashed", description: Text(route.name))
        }
    }

    @ViewBuilder
    static func managerPage(_ kind: PortalManagerKind) -> some View {
        switch kind {
        case .apiKeys:
            ApiKeysManagerView()
        case .apiMethodGrants:
            ApiMethodGrantsManagerView()
        case .portalPageGrants:
            PortalPageGrantsManagerView()
        }
    }
}
