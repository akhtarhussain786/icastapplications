class DocumentHeaderModel {
  final String id;
  final String docNo;
  final String docDate;
  final String status; // 'DRAFT', 'APPROVED', 'PARTIAL', 'CLOSED', 'CANCELLED'
  final double totalQty;
  final double subtotalAmount;
  final double taxAmount;
  final double otherCharges;
  final double totalAmount;
  final String? supplierId;
  final String? customerId;
  final String? remarks;
  final Map<String, dynamic> raw;

  DocumentHeaderModel({
    required this.id,
    required this.docNo,
    required this.docDate,
    required this.status,
    this.totalQty = 0,
    this.subtotalAmount = 0,
    this.taxAmount = 0,
    this.otherCharges = 0,
    this.totalAmount = 0,
    this.supplierId,
    this.customerId,
    this.remarks,
    this.raw = const {},
  });

  factory DocumentHeaderModel.fromJson(Map<String, dynamic> json) {
    // Look for common number fields: po_no, grn_no, invoice_no, entry_no, doc_no
    final docNo = json['po_no'] ??
        json['grn_no'] ??
        json['invoice_no'] ??
        json['heat_no'] ??
        json['order_no'] ??
        json['advice_no'] ??
        json['tc_no'] ??
        json['entry_no'] ??
        json['doc_no'] ??
        '';

    final docDate = json['po_date'] ??
        json['grn_date'] ??
        json['invoice_date'] ??
        json['melt_date'] ??
        json['order_date'] ??
        json['advice_date'] ??
        json['tc_date'] ??
        json['date'] ??
        json['created_at'] ??
        '';

    return DocumentHeaderModel(
      id: json['id'] ?? '',
      docNo: docNo.toString(),
      docDate: docDate.toString().split('T').first,
      status: (json['status'] ?? 'DRAFT').toString().toUpperCase(),
      totalQty: (json['total_qty'] ?? json['qty'] ?? 0).toDouble(),
      subtotalAmount: (json['subtotal_amount'] ?? json['subtotal'] ?? 0).toDouble(),
      taxAmount: (json['tax_amount'] ?? json['total_tax'] ?? 0).toDouble(),
      otherCharges: (json['other_charges'] ?? 0).toDouble(),
      totalAmount: (json['total_amount'] ?? 0).toDouble(),
      supplierId: json['supplier_id'],
      customerId: json['customer_id'],
      remarks: json['remarks'],
      raw: json,
    );
  }
}

class DocumentItemModel {
  String? id;
  String itemId;
  String itemCode;
  String itemName;
  String uom;
  double qty;
  double receivedQty;
  double rate;
  double discountPct;
  String? deliveryDate;
  double tolerancePct;
  bool tcRequired;
  String? hsnCode;
  String? gstTemplateId;
  double cgstRate;
  double sgstRate;
  double igstRate;
  double cgstAmount;
  double sgstAmount;
  double igstAmount;
  double amount;
  String? description;

  DocumentItemModel({
    this.id,
    required this.itemId,
    required this.itemCode,
    required this.itemName,
    this.uom = 'KG',
    this.qty = 1.0,
    this.receivedQty = 0.0,
    this.rate = 0.0,
    this.discountPct = 0.0,
    this.deliveryDate,
    this.tolerancePct = 0.0,
    this.tcRequired = false,
    this.hsnCode,
    this.gstTemplateId,
    this.cgstRate = 0.0,
    this.sgstRate = 0.0,
    this.igstRate = 0.0,
    this.cgstAmount = 0.0,
    this.sgstAmount = 0.0,
    this.igstAmount = 0.0,
    this.amount = 0.0,
    this.description,
  });

  factory DocumentItemModel.fromJson(Map<String, dynamic> json) {
    return DocumentItemModel(
      id: json['id'],
      itemId: json['item_id'] ?? json['casting_id'] ?? '',
      itemCode: json['item_code'] ?? '',
      itemName: json['item_name'] ?? json['item_description'] ?? '',
      uom: json['uom'] ?? 'KG',
      qty: (json['qty'] ?? json['ordered_qty'] ?? json['required_qty'] ?? 1.0).toDouble(),
      receivedQty: (json['received_qty'] ?? 0.0).toDouble(),
      rate: (json['rate'] ?? 0.0).toDouble(),
      discountPct: (json['discount_pct'] ?? 0.0).toDouble(),
      deliveryDate: json['delivery_date'],
      tolerancePct: (json['tolerance_pct'] ?? 0.0).toDouble(),
      tcRequired: json['tc_required'] ?? false,
      hsnCode: json['hsn_code'],
      gstTemplateId: json['gst_template_id'],
      cgstRate: (json['cgst_rate'] ?? 0.0).toDouble(),
      sgstRate: (json['sgst_rate'] ?? 0.0).toDouble(),
      igstRate: (json['igst_rate'] ?? 0.0).toDouble(),
      cgstAmount: (json['cgst_amount'] ?? 0.0).toDouble(),
      sgstAmount: (json['sgst_amount'] ?? 0.0).toDouble(),
      igstAmount: (json['igst_amount'] ?? 0.0).toDouble(),
      amount: (json['amount'] ?? 0.0).toDouble(),
      description: json['description'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'item_id': itemId,
      'item_code': itemCode,
      'item_name': itemName,
      'uom': uom,
      'qty': qty,
      'received_qty': receivedQty,
      'rate': rate,
      'discount_pct': discountPct,
      'delivery_date': deliveryDate,
      'tolerance_pct': tolerancePct,
      'tc_required': tcRequired,
      'hsn_code': hsnCode,
      'gst_template_id': gstTemplateId,
      'cgst_rate': cgstRate,
      'sgst_rate': sgstRate,
      'igst_rate': igstRate,
      'cgst_amount': cgstAmount,
      'sgst_amount': sgstAmount,
      'igst_amount': igstAmount,
      'amount': amount,
      'description': description,
    };
  }
}

class DocumentAttachmentModel {
  final String id;
  final String fileName;
  final String filePath;
  final int fileSize;
  final String? mimeType;
  final String? uploadedAt;

  DocumentAttachmentModel({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.fileSize,
    this.mimeType,
    this.uploadedAt,
  });

  factory DocumentAttachmentModel.fromJson(Map<String, dynamic> json) {
    return DocumentAttachmentModel(
      id: json['id'] ?? '',
      fileName: json['file_name'] ?? '',
      filePath: json['file_path'] ?? '',
      fileSize: json['file_size'] ?? 0,
      mimeType: json['mime_type'],
      uploadedAt: json['created_at'],
    );
  }
}

class DocumentApprovalModel {
  final String id;
  final String action;
  final String? statusFrom;
  final String? statusTo;
  final String? userName;
  final String? comments;
  final String? createdAt;

  DocumentApprovalModel({
    required this.id,
    required this.action,
    this.statusFrom,
    this.statusTo,
    this.userName,
    this.comments,
    this.createdAt,
  });

  factory DocumentApprovalModel.fromJson(Map<String, dynamic> json) {
    return DocumentApprovalModel(
      id: json['id'] ?? '',
      action: json['action'] ?? '',
      statusFrom: json['status_from'],
      statusTo: json['status_to'],
      userName: json['full_name'] ?? json['username'],
      comments: json['comments'],
      createdAt: json['created_at'],
    );
  }
}
