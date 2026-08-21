$PBExportHeader$w_std_window.srw
forward
global type w_std_window from window
end type
end forward

global type w_std_window from window
int X=402
int Y=184
int Width=1000
int Height=600
boolean TitleBar=true
boolean ControlMenu=true
boolean MinimizeBox=true
boolean MaximizeBox=true
boolean Resizable=true
string Icon="AppIcon!"
long BackColor=16777215
event ue_setflag ( )
end type
global w_std_window w_std_window

forward prototypes
public subroutine of_init ()
public subroutine of_apply_standard_style ()
public subroutine of_center_window ()
public subroutine of_apply_standard_button_style (commandbutton acb_button, string as_button_type)
public subroutine of_apply_standard_field_style (singlelineedit asle_field, string as_field_type)
public subroutine of_apply_standard_label_style (statictext ast_label, string as_label_type)
public subroutine of_apply_standard_multiline_style (multilineedit amle_field)
public subroutine of_apply_standard_editmask_style (editmask aem_field, string as_field_type)
public subroutine of_apply_standard_grid_style (datawindow adw_grid)
public subroutine of_apply_standard_ddlb_style (dropdownlistbox addlb_control)
end prototypes

type variables
nvo_design_standards inv_standards
eon_appeon_resize ieon_resize
boolean ib_initialized = false
end variables

event open;call super::open;

of_init()

if This.WindowType <> mdi! and This.WindowType <> mdihelp! then
	ieon_resize = Create eon_appeon_resize
	ieon_resize.of_init(This, True)
	ieon_resize.of_fontresize(True, 3)
	ieon_resize.of_zoom(False, 3)
	Event ue_setflag()
end if

end event

event close;call super::close;

if isvalid(inv_standards) then destroy inv_standards
if isvalid(ieon_resize) then destroy ieon_resize

end event

event resize;
if not isvalid(ieon_resize) then return

try
	ieon_resize.of_resize(this, newwidth, newheight, false)
catch (RuntimeError e)
end try
end event

event ue_setflag();
end event

public subroutine of_init ()

if ib_initialized then return

try
	if isnull(inv_standards) or not isvalid(inv_standards) then
		inv_standards = create nvo_design_standards
		inv_standards.of_init()
	end if

	of_apply_standard_style()

	ib_initialized = true

catch (RuntimeError e)
	// no interrumpir al usuario
end try

end subroutine

public subroutine of_apply_standard_style ()

this.BackColor = inv_standards.of_get_color("background")

end subroutine

public subroutine of_center_window ()

environment lenv
integer li_rc
integer li_new_x, li_new_y

li_rc = GetEnvironment(lenv)
if li_rc = 1 then
	li_new_x = (lenv.ScreenWidth - this.Width) / 2
	li_new_y = (lenv.ScreenHeight - this.Height) / 2
	if li_new_x < 0 then li_new_x = 0
	if li_new_y < 0 then li_new_y = 0
	this.Move(li_new_x, li_new_y)
end if

end subroutine

public subroutine of_apply_standard_button_style (commandbutton acb_button, string as_button_type)

acb_button.Height = inv_standards.of_get_control_height("button")

end subroutine

public subroutine of_apply_standard_field_style (singlelineedit asle_field, string as_field_type)

asle_field.Height = inv_standards.of_get_control_height("field")
asle_field.Width = inv_standards.of_get_control_width(as_field_type)

end subroutine

public subroutine of_apply_standard_label_style (statictext ast_label, string as_label_type)

end subroutine

public subroutine of_apply_standard_multiline_style (multilineedit amle_field)

amle_field.Height = inv_standards.of_get_control_height("field_tall")

end subroutine

public subroutine of_apply_standard_editmask_style (editmask aem_field, string as_field_type)

aem_field.Height = inv_standards.of_get_control_height("field")
aem_field.Width = inv_standards.of_get_control_width(as_field_type)

end subroutine

public subroutine of_apply_standard_grid_style (datawindow adw_grid)

if adw_grid.DataObject <> "" then
	adw_grid.Object.DataWindow.Color = string(inv_standards.of_get_color("background"))
end if

end subroutine

public subroutine of_apply_standard_ddlb_style (dropdownlistbox addlb_control)

end subroutine

