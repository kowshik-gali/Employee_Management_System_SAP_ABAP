@EndUserText.label : 'Department Master Table'
@AbapCatalog.enhancement.category : #NOT_EXTENSIBLE
@AbapCatalog.tableCategory : #TRANSPARENT
@AbapCatalog.deliveryClass : #C
@AbapCatalog.dataMaintenance : #ALLOWED
define table zemp_dept {
  key mandt   : mandt not null;
  key dept_id : zde_dept_id not null;
  dept_name   : zde_dept_name;
  cost_center : zde_cost_center;
  location    : zde_location;
}
