# SAP ABAP Project: Employee Management System (EMS)
## Phase 4: Employee Registration, Update, & Delete Modules (Module Pool)

**Main Program Name:** `SAPMZEMP_MAINTAIN` (Module Pool)  
**Function Group:** `ZEMP_FG_CORE`  
**Transaction Code:** `ZEMP_MAINTAIN`  
**Target Release:** SAP NetWeaver 7.5 / SAP S/4HANA  
**Author:** Senior SAP ABAP Consultant  

---

## 1. Architectural Overview & Dialog Flow

The **Employee Maintenance Module Pool** (`SAPMZEMP_MAINTAIN`) represents the core transactional component of the Employee Management System. It is engineered using standard SAP Dialog Programming principles, segregating screen navigation, business validation, data locking, and database updates into dedicated Include programs.

```
+-----------------------------------------------------------------------+
|                        SCREEN 1000 (Initial Mode)                     |
|         [ Radio Buttons: (•) Register  ( ) Update  ( ) Delete ]       |
|         [ Employee ID:   10000005                             ]       |
+-----------------------------------------------------------------------+
                                    |
            PAI: Validate Input, Call ENQUEUE Lock / Validation FM
                                    v
+-----------------------------------------------------------------------+
|                       SCREEN 2000 (Detail Screen)                     |
|         PBO: Dynamically adjusts fields (Editable / Read-Only)        |
|         PAI: Save / Delete actions -> Database MODIFY / DELETE        |
|              Unlocks record via DEQUEUE                               |
+-----------------------------------------------------------------------+
```

### Advanced Enterprise Features Implemented:
1. **Pessimistic Locking (Concurrency Control):** Implements `ENQUEUE_EZEMP_MASTER` and `DEQUEUE_EZEMP_MASTER` to prevent race conditions when multiple HR admins attempt to modify the same employee.
2. **Modularized Validation (Function Module):** Uses a dedicated Function Module (`Z_EMP_VALIDATE_REGISTRATION`) inside Function Group `ZEMP_FG_CORE` to perform pre-registration validation checks.
3. **PBO Dynamic Screen Control:** Utilizes `LOOP AT SCREEN` to dynamically disable input fields during Update (Key field read-only) and Delete (All fields read-only) modes.
4. **Clean Exit Handling:** Uses `AT EXIT-COMMAND` (Module type `E`) to allow immediate navigation out of screens without triggering mandatory field checks.

---

## 2. Function Group & Function Module Definitions

### 2.1. Function Group Top Include: `LZEMP_FG_CORETOP`
```abap
*&---------------------------------------------------------------------*
*& Include LZEMP_FG_CORETOP
*& Description: Global Declarations for Function Group ZEMP_FG_CORE
*&---------------------------------------------------------------------*
FUNCTION-POOL zemp_fg_core MESSAGE-ID zemp_msg.

" Global Data Definitions for Function Group
DATA: gv_valid TYPE abap_bool.
```

### 2.2. Function Group Main Include: `LZEMP_FG_COREUXX`
```abap
*&---------------------------------------------------------------------*
*& Include LZEMP_FG_COREUXX
*& Description: System-generated include holding FM includes
*&---------------------------------------------------------------------*
INCLUDE LZEMP_FG_CORETOP.              " Global Data
INCLUDE LZEMP_FG_COREU01.              " FM: Z_EMP_VALIDATE_REGISTRATION
* INCLUDE LZEMP_FG_COREU02.            " FM: Z_EMP_CALCULATE_SALARY (Phase 6)
```

### 2.3. Function Module: `Z_EMP_VALIDATE_REGISTRATION` (`LZEMP_FG_COREU01`)
```abap
FUNCTION z_emp_validate_registration.
*"----------------------------------------------------------------------
*"*"Local Interface:
*"  IMPORTING
*"     REFERENCE(IV_EMP_ID) TYPE  ZDE_EMP_ID
*"     REFERENCE(IV_DEPT_ID) TYPE  ZDE_DEPT_ID OPTIONAL
*"     REFERENCE(IV_DOB) TYPE  ZDE_DOB OPTIONAL
*"  EXPORTING
*"     REFERENCE(EV_VALID) TYPE  ABAP_BOOL
*"  EXCEPTIONS
*"      EMPLOYEE_EXISTS
*"      INVALID_DEPARTMENT
*"      INVALID_AGE
*"----------------------------------------------------------------------

  " Initialize export parameter
  ev_valid = abap_false.

  " 1. Check if Employee ID already exists in ZEMP_MASTER
  SELECT SINGLE emp_id FROM zemp_master
    WHERE emp_id = @iv_emp_id
    INTO @DATA(lv_existing_id).

  IF sy-subrc = 0.
    RAISE employee_exists.
  ENDIF.

  " 2. If Department ID is provided, verify it exists in ZEMP_DEPT
  IF iv_dept_id IS NOT INITIAL.
    SELECT SINGLE dept_id FROM zemp_dept
      WHERE dept_id = @iv_dept_id
      INTO @DATA(lv_existing_dept).

    IF sy-subrc <> 0.
      RAISE invalid_department.
    ENDIF.
  ENDIF.

  " 3. If DOB is provided, validate age is >= 18 years
  IF iv_dob IS NOT INITIAL.
    " Calculate age difference in days (approximate for 18 years = 6570 days)
    DATA(lv_age_days) = sy-datum - iv_dob.
    IF lv_age_days < 6570 OR iv_dob > sy-datum.
      RAISE invalid_age.
    ENDIF.
  ENDIF.

  " If all validations pass
  ev_valid = abap_true.

ENDFUNCTION.
```

---

## 3. Module Pool Program & Includes

### 3.1. Main Module Pool Program: `SAPMZEMP_MAINTAIN`
```abap
*&---------------------------------------------------------------------*
*& Module Pool SAPMZEMP_MAINTAIN
*&---------------------------------------------------------------------*
*& Description: Employee Master Data Maintenance (Reg/Upd/Del)
*& Package:     ZEMP_MGMT
*& T-Code:      ZEMP_MAINTAIN
*& Target:      SAP NetWeaver 7.5 / S/4HANA
*&---------------------------------------------------------------------*
INCLUDE mzemp_maintaintop.             " Global Declarations
INCLUDE mzemp_maintaino01.             " PBO Modules
INCLUDE mzemp_maintaini01.             " PAI Modules
INCLUDE mzemp_maintainf01.             " Subroutines / Form Routines
```

---

### 3.2. Top Include: `MZEMP_MAINTAINTOP`
```abap
*&---------------------------------------------------------------------*
*& Include MZEMP_MAINTAINTOP
*& Description: Global Data Declarations for Module Pool
*&---------------------------------------------------------------------*
PROGRAM sapmzemp_maintain MESSAGE-ID zemp_msg.

*----------------------------------------------------------------------*
*       TABLES & WORK AREAS
*----------------------------------------------------------------------*
" Declare database tables to establish link with Dynpro screen fields
TABLES: zemp_master, zemp_dept.

" Declare OK_CODE to capture user actions on screens
DATA: ok_code     TYPE sy-ucomm,
      save_ok     TYPE sy-ucomm.

*----------------------------------------------------------------------*
*       SCREEN CONTROL VARIABLES (Screen 1000)
*----------------------------------------------------------------------*
DATA: gv_mode_reg TYPE abap_bool,
      gv_mode_upd TYPE abap_bool,
      gv_mode_del TYPE abap_bool,
      gv_emp_id   TYPE zemp_master-emp_id.

*----------------------------------------------------------------------*
*       GLOBAL STATE VARIABLES
*----------------------------------------------------------------------*
DATA: gv_action_mode TYPE char3, " 'REG', 'UPD', or 'DEL'
      gv_locked      TYPE abap_bool.
```

---

### 3.3. PBO Include: `MZEMP_MAINTAINO01`
```abap
*&---------------------------------------------------------------------*
*& Include MZEMP_MAINTAINO01
*& Description: Process Before Output (PBO) Modules
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Module STATUS_1000 OUTPUT
*& Description: Sets GUI Status and Titlebar for Initial Screen 1000
*&---------------------------------------------------------------------*
MODULE status_1000 OUTPUT.
  SET PF-STATUS 'ZSTATUS_MAIN'.
  SET TITLEBAR 'TIT_1000'. " Title: Employee Maintenance - Initial Screen
  
  " Initialize default radio button on first load
  IF gv_mode_reg IS INITIAL AND gv_mode_upd IS INITIAL AND gv_mode_del IS INITIAL.
    gv_mode_reg = abap_true.
  ENDIF.
ENDMODULE.

*&---------------------------------------------------------------------*
*& Module STATUS_2000 OUTPUT
*& Description: Sets GUI Status and Titlebar for Detail Screen 2000
*&---------------------------------------------------------------------*
MODULE status_2000 OUTPUT.
  SET PF-STATUS 'ZSTATUS_MAIN'.
  
  IF gv_action_mode = 'REG'.
    SET TITLEBAR 'TIT_2000_REG'. " Title: Employee Registration
  ELSEIF gv_action_mode = 'UPD'.
    SET TITLEBAR 'TIT_2000_UPD'. " Title: Update Employee Master Data
  ELSEIF gv_action_mode = 'DEL'.
    SET TITLEBAR 'TIT_2000_DEL'. " Title: Delete Employee Record
  ENDIF.
ENDMODULE.

*&---------------------------------------------------------------------*
*& Module MODIFY_SCREEN_2000 OUTPUT
*& Description: Dynamically adjusts screen element attributes
*&---------------------------------------------------------------------*
MODULE modify_screen_2000 OUTPUT.
  LOOP AT SCREEN.
    " Prevent modification of Employee ID on Detail Screen in all modes
    IF screen-name = 'ZEMP_MASTER-EMP_ID'.
      screen-input = 0.
      MODIFY SCREEN.
    ENDIF.

    " In Delete mode, make all fields read-only
    IF gv_action_mode = 'DEL'.
      IF screen-group1 = 'DAT'. " Group 'DAT' assigned to all data input fields
        screen-input = 0.
        MODIFY SCREEN.
      ENDIF.
    ENDIF.
  ENDLOOP.
ENDMODULE.
```

---

### 3.4. PAI Include: `MZEMP_MAINTAINI01`
```abap
*&---------------------------------------------------------------------*
*& Include MZEMP_MAINTAINI01
*& Description: Process After Input (PAI) Modules
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Module EXIT_COMMAND INPUT
*& Description: Handles Exit icons (Back, Exit, Cancel) without validation
*&---------------------------------------------------------------------*
MODULE exit_command INPUT.
  save_ok = ok_code.
  CLEAR ok_code.

  CASE save_ok.
    WHEN 'BACK' OR 'CANC'.
      IF gv_locked = abap_true.
        PERFORM dequeue_employee.
      ENDIF.
      LEAVE TO SCREEN 1000.
    WHEN 'EXIT'.
      IF gv_locked = abap_true.
        PERFORM dequeue_employee.
      ENDIF.
      LEAVE PROGRAM.
  ENDCASE.
ENDMODULE.

*&---------------------------------------------------------------------*
*& Module USER_COMMAND_1000 INPUT
*& Description: Processes user actions on Initial Screen 1000
*&---------------------------------------------------------------------*
MODULE user_command_1000 INPUT.
  save_ok = ok_code.
  CLEAR ok_code.

  CASE save_ok.
    WHEN 'ENTER' OR 'EXEC'.
      " Validate that Employee ID is entered
      IF gv_emp_id IS INITIAL.
        MESSAGE e012(zemp_msg). " Mandatory fields are missing.
      ENDIF.

      " Determine execution mode
      IF gv_mode_reg = abap_true.
        gv_action_mode = 'REG'.
        PERFORM process_pre_registration.
      ELSEIF gv_mode_upd = abap_true.
        gv_action_mode = 'UPD'.
        PERFORM process_pre_update.
      ELSEIF gv_mode_del = abap_true.
        gv_action_mode = 'DEL'.
        PERFORM process_pre_delete.
      ENDIF.

      " If all checks pass, transition to Screen 2000
      CALL SCREEN 2000.
  ENDCASE.
ENDMODULE.

*&---------------------------------------------------------------------*
*& Module USER_COMMAND_2000 INPUT
*& Description: Processes Save / Delete actions on Detail Screen 2000
*&---------------------------------------------------------------------*
MODULE user_command_2000 INPUT.
  save_ok = ok_code.
  CLEAR ok_code.

  CASE save_ok.
    WHEN 'SAVE'.
      IF gv_action_mode = 'REG' OR gv_action_mode = 'UPD'.
        PERFORM save_employee_data.
      ELSE.
        MESSAGE e000(zemp_msg) WITH 'Save action not valid in Delete mode.' '' '' ''.
      ENDIF.

    WHEN 'DELETE'.
      IF gv_action_mode = 'DEL'.
        PERFORM delete_employee_data.
      ELSE.
        MESSAGE e000(zemp_msg) WITH 'Delete action only valid in Delete mode.' '' '' ''.
      ENDIF.
  ENDCASE.
ENDMODULE.
```

---

### 3.5. Form Routines Include: `MZEMP_MAINTAINF01`
```abap
*&---------------------------------------------------------------------*
*& Include MZEMP_MAINTAINF01
*& Description: Subroutines for Database Operations & Locking
*&---------------------------------------------------------------------*

*&---------------------------------------------------------------------*
*& Form PROCESS_PRE_REGISTRATION
*& Description: Pre-validates Employee ID for Registration
*&---------------------------------------------------------------------*
FORM process_pre_registration.
  " Clear global table work area
  CLEAR zemp_master.
  zemp_master-emp_id = gv_emp_id.

  " Call validation FM to ensure ID does not already exist
  CALL FUNCTION 'Z_EMP_VALIDATE_REGISTRATION'
    EXPORTING
      iv_emp_id          = gv_emp_id
    EXCEPTIONS
      employee_exists    = 1
      OTHERS             = 2.

  IF sy-subrc = 1.
    MESSAGE e004(zemp_msg) WITH gv_emp_id. " Employee &1 already exists.
  ELSEIF sy-subrc = 2.
    MESSAGE e000(zemp_msg) WITH 'Unknown error during validation.' '' '' ''.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form PROCESS_PRE_UPDATE
*& Description: Locks and loads existing record for Update
*&---------------------------------------------------------------------*
FORM process_pre_update.
  " 1. Enqueue (Lock) the employee record
  PERFORM enqueue_employee.

  " 2. Fetch existing data from database into Dynpro table work area
  SELECT SINGLE * FROM zemp_master
    WHERE emp_id = @gv_emp_id
    INTO @zemp_master.

  IF sy-subrc <> 0.
    PERFORM dequeue_employee.
    MESSAGE e005(zemp_msg) WITH gv_emp_id. " Employee &1 does not exist.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form PROCESS_PRE_DELETE
*& Description: Locks and loads existing record for Deletion
*&---------------------------------------------------------------------*
FORM process_pre_delete.
  " Same initial logic as update: lock and load data
  PERFORM process_pre_update.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form SAVE_EMPLOYEE_DATA
*& Description: Validates screen input and upserts ZEMP_MASTER
*&---------------------------------------------------------------------*
FORM save_employee_data.
  " 1. Mandatory field check
  IF zemp_master-first_name IS INITIAL OR zemp_master-last_name IS INITIAL OR zemp_master-dept_id IS INITIAL.
    MESSAGE e012(zemp_msg). " Mandatory fields are missing.
  ENDIF.

  " 2. Business Validations via FM (Department check & Age check)
  CALL FUNCTION 'Z_EMP_VALIDATE_REGISTRATION'
    EXPORTING
      iv_emp_id          = zemp_master-emp_id
      iv_dept_id         = zemp_master-dept_id
      iv_dob             = zemp_master-dob
    EXCEPTIONS
      employee_exists    = 1 " Ignored here since we are updating/saving
      invalid_department = 2
      invalid_age        = 3
      OTHERS             = 4.

  IF sy-subrc = 2.
    MESSAGE e006(zemp_msg) WITH zemp_master-dept_id. " Department &1 does not exist.
  ELSEIF sy-subrc = 3.
    MESSAGE e007(zemp_msg). " Please enter a valid Date of Birth.
  ENDIF.

  " 3. Set audit fields
  IF gv_action_mode = 'REG'.
    zemp_master-created_by = sy-uname.
    zemp_master-created_on = sy-datum.
  ENDIF.
  zemp_master-mandt = sy-mandt.

  " 4. Database Modification
  MODIFY zemp_master FROM @zemp_master.
  IF sy-subrc = 0.
    " Initialize skeleton salary record if new registration
    IF gv_action_mode = 'REG'.
      DATA(ls_salary) = VALUE zemp_salary(
        mandt        = sy-mandt
        emp_id       = zemp_master-emp_id
        curr_code    = 'USD'
        basic_pay    = '0.00'
        allowances   = '0.00'
        deductions   = '0.00'
        net_salary   = '0.00'
        last_calc_on = sy-datum
      ).
      INSERT zemp_salary FROM @ls_salary.
    ENDIF.

    COMMIT WORK AND WAIT.
    IF gv_locked = abap_true.
      PERFORM dequeue_employee.
    ENDIF.

    IF gv_action_mode = 'REG'.
      MESSAGE s001(zemp_msg) WITH zemp_master-emp_id. " Employee &1 successfully registered.
    ELSE.
      MESSAGE s002(zemp_msg) WITH zemp_master-emp_id. " Employee &1 master data successfully updated.
    ENDIF.
    LEAVE TO SCREEN 1000.
  ELSE.
    ROLLBACK WORK.
    MESSAGE e000(zemp_msg) WITH 'Database update failed.' '' '' ''.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form DELETE_EMPLOYEE_DATA
*& Description: Removes employee from Master and Salary tables
*&---------------------------------------------------------------------*
FORM delete_employee_data.
  " Delete from child table first (Salary)
  DELETE FROM zemp_salary WHERE emp_id = @gv_emp_id.
  
  " Delete from parent table (Master)
  DELETE FROM zemp_master WHERE emp_id = @gv_emp_id.

  IF sy-subrc = 0.
    COMMIT WORK AND WAIT.
    PERFORM dequeue_employee.
    MESSAGE s003(zemp_msg) WITH gv_emp_id. " Employee &1 successfully deleted.
    LEAVE TO SCREEN 1000.
  ELSE.
    ROLLBACK WORK.
    MESSAGE e000(zemp_msg) WITH 'Deletion failed.' '' '' ''.
  ENDIF.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form ENQUEUE_EMPLOYEE
*& Description: Sets Exclusive Lock on Employee Record
*&---------------------------------------------------------------------*
FORM enqueue_employee.
  CALL FUNCTION 'ENQUEUE_EZEMP_MASTER'
    EXPORTING
      mode_zemp_master = 'E'
      mandt            = sy-mandt
      emp_id           = gv_emp_id
    EXCEPTIONS
      foreign_lock     = 1
      system_failure   = 2
      OTHERS           = 3.

  IF sy-subrc = 1.
    " Lock on employee &1 failed. Being edited by &2.
    MESSAGE e009(zemp_msg) WITH gv_emp_id sy-msgv1.
  ELSEIF sy-subrc <> 0.
    MESSAGE e000(zemp_msg) WITH 'System failure during locking.' '' '' ''.
  ENDIF.

  gv_locked = abap_true.
ENDFORM.

*&---------------------------------------------------------------------*
*& Form DEQUEUE_EMPLOYEE
*& Description: Releases Exclusive Lock on Employee Record
*&---------------------------------------------------------------------*
FORM dequeue_employee.
  CALL FUNCTION 'DEQUEUE_EZEMP_MASTER'
    EXPORTING
      mode_zemp_master = 'E'
      mandt            = sy-mandt
      emp_id           = gv_emp_id.

  gv_locked = abap_false.
ENDFORM.
```

---

## 4. Screen Painter Definitions (`SE51`)

### 4.1. Screen 1000 (Initial Mode Selection Screen)
* **Screen Type:** Normal Screen
* **Next Screen:** 1000

#### Flow Logic:
```abap
PROCESS BEFORE OUTPUT.
  MODULE status_1000.

PROCESS AFTER INPUT.
  MODULE exit_command AT EXIT-COMMAND.
  MODULE user_command_1000.
```

#### Screen Elements Table:
| Element Name | Element Type | Text / Dict Link | Modification Group | Output Only |
| :--- | :--- | :--- | :--- | :--- |
| `GV_MODE_REG` | Radio Button | Register Employee | `---` | ` ` |
| `GV_MODE_UPD` | Radio Button | Update Employee | `---` | ` ` |
| `GV_MODE_DEL` | Radio Button | Delete Employee | `---` | ` ` |
| `TEXT_EMP_ID` | Text Field | Employee ID: | `---` | `X` |
| `GV_EMP_ID` | Input/Output | `ZEMP_MASTER-EMP_ID`| `---` | ` ` |

---

### 4.2. Screen 2000 (Employee Detail Screen)
* **Screen Type:** Normal Screen
* **Next Screen:** 2000

#### Flow Logic:
```abap
PROCESS BEFORE OUTPUT.
  MODULE status_2000.
  MODULE modify_screen_2000.

PROCESS AFTER INPUT.
  MODULE exit_command AT EXIT-COMMAND.
  MODULE user_command_2000.
```

#### Screen Elements Table:
| Element Name | Element Type | Dict Link (Table-Field) | Mod Group (Group1) | Output Only |
| :--- | :--- | :--- | :--- | :--- |
| `TEXT_ID` | Text Field | Employee ID: | `---` | `X` |
| `ZEMP_MASTER-EMP_ID` | Input/Output | `ZEMP_MASTER-EMP_ID` | `---` | ` ` (PBO modified) |
| `TEXT_FN` | Text Field | First Name: | `---` | `X` |
| `ZEMP_MASTER-FIRST_NAME`| Input/Output | `ZEMP_MASTER-FIRST_NAME` | `DAT` | ` ` |
| `TEXT_LN` | Text Field | Last Name: | `---` | `X` |
| `ZEMP_MASTER-LAST_NAME` | Input/Output | `ZEMP_MASTER-LAST_NAME` | `DAT` | ` ` |
| `TEXT_DEPT` | Text Field | Department ID: | `---` | `X` |
| `ZEMP_MASTER-DEPT_ID` | Input/Output | `ZEMP_MASTER-DEPT_ID` | `DAT` | ` ` |
| `TEXT_DOB` | Text Field | Date of Birth: | `---` | `X` |
| `ZEMP_MASTER-DOB` | Input/Output | `ZEMP_MASTER-DOB` | `DAT` | ` ` |
| `TEXT_JOIN` | Text Field | Date Joined: | `---` | `X` |
| `ZEMP_MASTER-DATE_JOINED`| Input/Output| `ZEMP_MASTER-DATE_JOINED`| `DAT` | ` ` |
| `TEXT_STAT` | Text Field | Status (A/I/S): | `---` | `X` |
| `ZEMP_MASTER-STATUS` | Input/Output | `ZEMP_MASTER-STATUS` | `DAT` | ` ` |

---

## 5. Menu Painter Definition (`SE41`)

### GUI Status: `ZSTATUS_MAIN`

#### Standard Toolbar:
* **`BACK`** (Green Arrow) - Function Type: Exit Command (`E`)
* **`EXIT`** (Yellow Arrow) - Function Type: Exit Command (`E`)
* **`CANC`** (Red Icon) - Function Type: Exit Command (`E`)

#### Application Toolbar (Direct Buttons):
* **`ENTER`** / **`EXEC`** (Execute / Continue Icon) - Active on Screen 1000
* **`SAVE`** (Diskette Icon) - Active on Screen 2000 (Reg/Upd modes)
* **`DELETE`** (Trash Can Icon) - Active on Screen 2000 (Delete mode)

#### Titlebars:
* **`TIT_1000`**: `Employee Maintenance - Initial Screen`
* **`TIT_2000_REG`**: `Employee Registration`
* **`TIT_2000_UPD`**: `Update Employee Master Data`
* **`TIT_2000_DEL`**: `Delete Employee Record`

---

## 6. Transaction Code Creation (`SE93`)

* **Transaction Code:** `ZEMP_MAINTAIN`
* **Transaction Type:** Dialog transaction (Online / Module Pool)
* **Program:** `SAPMZEMP_MAINTAIN`
* **Screen Number:** `1000`
* **Authorization Object:** None (Open for project demo)
* **GUI Support:** SAP GUI for Windows, SAP GUI for HTML, SAP GUI for Java.

---

## 7. Line-by-Line Code Explanation

### Function Group `ZEMP_FG_CORE` (`LZEMP_FG_CORETOP`)
* `FUNCTION-POOL zemp_fg_core MESSAGE-ID zemp_msg.`: Declares the function group program pool and binds `ZEMP_MSG`.
* `DATA: gv_valid TYPE abap_bool.`: Global boolean flag accessible across all FMs within this function group.

### Function Module `Z_EMP_VALIDATE_REGISTRATION`
* `FUNCTION z_emp_validate_registration.`: Starts the function module definition.
* `IMPORTING REFERENCE(IV_EMP_ID) TYPE ZDE_EMP_ID...`: Defines input parameters passed by reference, using custom Data Elements. `OPTIONAL` keyword allows partial checks (e.g. checking only `EMP_ID` without `DEPT_ID`).
* `ev_valid = abap_false.`: Initializes the output success flag to false (`' '`).
* `SELECT SINGLE emp_id FROM zemp_master WHERE emp_id = @iv_emp_id INTO @DATA(lv_existing_id).`: Checks if the employee ID already exists in the database.
* `IF sy-subrc = 0. RAISE employee_exists. ENDIF.`: If found, raises the classic exception `EMPLOYEE_EXISTS`, passing control back to the calling program.
* `IF iv_dept_id IS NOT INITIAL. SELECT SINGLE dept_id...`: If a department ID is provided, validates its existence in `ZEMP_DEPT`.
* `IF sy-subrc <> 0. RAISE invalid_department.`: If department does not exist in master table, raises `INVALID_DEPARTMENT`.
* `DATA(lv_age_days) = sy-datum - iv_dob.`: Calculates the difference between the current system date (`sy-datum`) and the employee's date of birth. In ABAP, subtracting two `DATS` fields yields the difference in days.
* `IF lv_age_days < 6570 OR iv_dob > sy-datum. RAISE invalid_age.`: `6570` days is approximately 18 years (`18 * 365.25`). If the employee is under 18 or the DOB is in the future, raises `INVALID_AGE`.
* `ev_valid = abap_true.`: If all checks pass, sets export parameter to true (`'X'`).

### Module Pool `SAPMZEMP_MAINTAIN` (`MZEMP_MAINTAINTOP`)
* `PROGRAM sapmzemp_maintain MESSAGE-ID zemp_msg.`: Declares the Module Pool program name.
* `TABLES: zemp_master, zemp_dept.`: Defines global table work areas. This is essential in Dialog Programming because Dynpro screen fields named `ZEMP_MASTER-FIRST_NAME` automatically read from and write to this global structure in memory.
* `DATA: ok_code TYPE sy-ucomm, save_ok TYPE sy-ucomm.`: `ok_code` receives the function code of buttons clicked by the user. `save_ok` is used to store `ok_code` immediately during PAI to prevent it from being overwritten during screen loops.
* `DATA: gv_mode_reg TYPE abap_bool...`: Variables linked directly to the Radio Buttons and Input field on Screen 1000.

### PBO Include `MZEMP_MAINTAINO01`
* `MODULE status_1000 OUTPUT.`: PBO module executed before Screen 1000 is displayed.
* `SET PF-STATUS 'ZSTATUS_MAIN'.`: Activates the custom menu bar and toolbar buttons.
* `SET TITLEBAR 'TIT_1000'.`: Sets the screen title text.
* `IF gv_mode_reg IS INITIAL... gv_mode_reg = abap_true.`: Selects the "Register" radio button by default when the transaction is launched.
* `MODULE modify_screen_2000 OUTPUT.`: PBO module for Screen 2000 to handle dynamic field activation.
* `LOOP AT SCREEN.`: Iterates through all UI elements on Screen 2000.
* `IF screen-name = 'ZEMP_MASTER-EMP_ID'. screen-input = 0. MODIFY SCREEN.`: Protects `EMP_ID` from being modified on Screen 2000, ensuring the primary key cannot be altered mid-transaction.
* `IF gv_action_mode = 'DEL'. IF screen-group1 = 'DAT'. screen-input = 0. MODIFY SCREEN.`: If the user chose Delete mode, iterates through all fields assigned to Modification Group `DAT` (First Name, Last Name, DOB, etc.) and sets `input = 0` (read-only), preventing edits during a delete operation.

### PAI Include `MZEMP_MAINTAINI01`
* `MODULE exit_command INPUT.`: Executed immediately when the user clicks an Exit icon (Back, Exit, Cancel). In the screen flow logic, this is called with `AT EXIT-COMMAND`, which bypasses automatic mandatory field checks.
* `save_ok = ok_code. CLEAR ok_code.`: Captures and clears `ok_code` to prevent infinite execution loops.
* `IF gv_locked = abap_true. PERFORM dequeue_employee. ENDIF.`: If the user exits mid-transaction, checks if a database lock is active and releases it immediately to prevent deadlocks.
* `LEAVE TO SCREEN 1000.` / `LEAVE PROGRAM.`: Navigates back to the initial screen or closes the transaction entirely.
* `MODULE user_command_1000 INPUT.`: Handles button clicks on Screen 1000.
* `IF gv_emp_id IS INITIAL. MESSAGE e012(zemp_msg).`: Validates that `EMP_ID` is filled. If blank, throws error `012` ("Mandatory fields are missing").
* `IF gv_mode_reg = abap_true... PERFORM process_pre_registration.`: Branches to the appropriate pre-process subroutine depending on which radio button is active.
* `CALL SCREEN 2000.`: Calls the detail screen.
* `MODULE user_command_2000 INPUT.`: Handles Save and Delete button clicks on Screen 2000.
* `WHEN 'SAVE'. IF gv_action_mode = 'REG' OR gv_action_mode = 'UPD'. PERFORM save_employee_data.`: Restricts the Save button to Registration and Update modes.
* `WHEN 'DELETE'. IF gv_action_mode = 'DEL'. PERFORM delete_employee_data.`: Restricts the Delete button to Delete mode.

### Form Routines Include `MZEMP_MAINTAINF01`
* `FORM process_pre_registration.`: Validates a new employee before registration.
* `CLEAR zemp_master. zemp_master-emp_id = gv_emp_id.`: Initializes the screen work area.
* `CALL FUNCTION 'Z_EMP_VALIDATE_REGISTRATION'...`: Calls our custom validation FM.
* `IF sy-subrc = 1. MESSAGE e004(zemp_msg) WITH gv_emp_id.`: If `EMPLOYEE_EXISTS` is raised (`sy-subrc = 1`), throws error `004` ("Employee &1 already exists in the system"), halting navigation to Screen 2000.
* `FORM process_pre_update.`: Prepares an existing record for update.
* `PERFORM enqueue_employee.`: Calls the locking subroutine to acquire an exclusive lock.
* `SELECT SINGLE * FROM zemp_master WHERE emp_id = @gv_emp_id INTO @zemp_master.`: Fetches the existing database record directly into the global `ZEMP_MASTER` table work area. This automatically populates all input fields on Screen 2000!
* `IF sy-subrc <> 0. PERFORM dequeue_employee. MESSAGE e005(zemp_msg)...`: If the record is not found, releases the lock and throws error `005` ("Employee &1 does not exist").
* `FORM save_employee_data.`: Upserts employee data.
* `IF zemp_master-first_name IS INITIAL... MESSAGE e012(zemp_msg).`: Performs explicit mandatory field checking before saving.
* `CALL FUNCTION 'Z_EMP_VALIDATE_REGISTRATION'...`: Re-verifies department existence and age limits before persisting.
* `zemp_master-created_by = sy-uname.`: Sets the creator username (`sy-uname`) and creation date (`sy-datum`).
* `MODIFY zemp_master FROM @zemp_master.`: Executes Open SQL upsert from the screen work area.
* `IF gv_action_mode = 'REG'. DATA(ls_salary) = VALUE zemp_salary( ... ). INSERT zemp_salary FROM @ls_salary.`: If this is a new registration, dynamically constructs and inserts a skeleton payroll record into `ZEMP_SALARY` with zeroed amounts, establishing the mandatory 1:1 relational link.
* `COMMIT WORK AND WAIT.`: Synchronously commits the database LUW.
* `PERFORM dequeue_employee.`: Releases the database lock.
* `MESSAGE s001(zemp_msg)... LEAVE TO SCREEN 1000.`: Displays success message `001` or `002` in the status bar and returns to Screen 1000 for the next transaction.
* `FORM delete_employee_data.`: Removes an employee record.
* `DELETE FROM zemp_salary WHERE emp_id = @gv_emp_id. DELETE FROM zemp_master WHERE emp_id = @gv_emp_id.`: Explicitly deletes the child salary record first, followed by the master record, preventing foreign key constraint violations in the database.
* `FORM enqueue_employee.`: Manages SAP lock objects.
* `CALL FUNCTION 'ENQUEUE_EZEMP_MASTER' EXPORTING mode_zemp_master = 'E'...`: Requests an Exclusive lock (`E`) on the target `EMP_ID`.
* `IF sy-subrc = 1. MESSAGE e009(zemp_msg) WITH gv_emp_id sy-msgv1.`: If `FOREIGN_LOCK` is raised (`sy-subrc = 1`), it means another user is currently editing this employee. `sy-msgv1` captures the username of the lock holder. Throws error `009` ("Lock on employee &1 failed. Being edited by &2").
* `gv_locked = abap_true.`: Sets the global lock flag to true.
* `FORM dequeue_employee.`: Releases locks.
* `CALL FUNCTION 'DEQUEUE_EZEMP_MASTER'...`: Releases the exclusive lock and sets `gv_locked = abap_false`.

---
*End of Phase 4 Deliverable. Awaiting stakeholder approval to proceed to Phase 5.*
