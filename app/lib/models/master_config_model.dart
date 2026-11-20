class MasterFieldModel {
  final String fieldName;
  final String label;
  final String dataType; // 'string', 'number', 'boolean', 'date', 'select', 'lookup', 'textarea'
  final bool isRequired;
  final bool isUnique;
  final String? lookupMasterKey;
  final String? lookupDisplayField;
  final String? lookupValueField;
  final dynamic defaultValue;
  final List<Map<String, dynamic>>? selectOptions;
  final bool gridVisible;
  final int gridOrder;
  final int formOrder;
  final String? validationRegex;

  MasterFieldModel({
    required this.fieldName,
    required this.label,
    required this.dataType,
    this.isRequired = false,
    this.isUnique = false,
    this.lookupMasterKey,
    this.lookupDisplayField,
    this.lookupValueField,
    this.defaultValue,
    this.selectOptions,
    this.gridVisible = true,
    this.gridOrder = 0,
    this.formOrder = 0,
    this.validationRegex,
  });

  factory MasterFieldModel.fromJson(Map<String, dynamic> json) {
    return MasterFieldModel(
      fieldName: json['fieldName'] ?? json['field_name'] ?? '',
      label: json['label'] ?? '',
      dataType: json['dataType'] ?? json['data_type'] ?? 'string',
      isRequired: json['isRequired'] ?? json['is_required'] ?? false,
      isUnique: json['isUnique'] ?? json['is_unique'] ?? false,
      lookupMasterKey: json['lookupMasterKey'] ?? json['lookup_master_key'],
      lookupDisplayField: json['lookupDisplayField'] ?? json['lookup_display_field'],
      lookupValueField: json['lookupValueField'] ?? json['lookup_value_field'],
      defaultValue: json['defaultValue'] ?? json['default_value'],
      selectOptions: (json['selectOptions'] ?? json['select_options']) != null
          ? List<Map<String, dynamic>>.from(json['selectOptions'] ?? json['select_options'])
          : null,
      gridVisible: json['gridVisible'] ?? json['grid_visible'] ?? true,
      gridOrder: json['gridOrder'] ?? json['grid_order'] ?? 0,
      formOrder: json['formOrder'] ?? json['form_order'] ?? 0,
      validationRegex: json['validationRegex'] ?? json['validation_regex'],
    );
  }
}

class MasterDefinitionModel {
  final String masterKey;
  final String title;
  final String tableName;
  final String singularName;
  final String category;
  final String? icon;
  final List<MasterFieldModel> fields;

  MasterDefinitionModel({
    required this.masterKey,
    required this.title,
    required this.tableName,
    required this.singularName,
    required this.category,
    this.icon,
    required this.fields,
  });

  factory MasterDefinitionModel.fromJson(Map<String, dynamic> json) {
    return MasterDefinitionModel(
      masterKey: json['masterKey'] ?? json['master_key'] ?? '',
      title: json['title'] ?? '',
      tableName: json['tableName'] ?? json['table_name'] ?? '',
      singularName: json['singularName'] ?? json['singular_name'] ?? '',
      category: json['category'] ?? 'CORE',
      icon: json['icon'],
      fields: (json['fields'] as List<dynamic>?)
              ?.map((f) => MasterFieldModel.fromJson(f as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

class MasterLookupItem {
  final String id;
  final String code;
  final String name;

  MasterLookupItem({
    required this.id,
    required this.code,
    required this.name,
  });

  factory MasterLookupItem.fromJson(Map<String, dynamic> json) {
    return MasterLookupItem(
      id: json['id'] ?? '',
      code: json['code'] ?? '',
      name: json['name'] ?? '',
    );
  }
}
