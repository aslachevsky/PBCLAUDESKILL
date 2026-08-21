$PBExportHeader$u_sle.sru
forward
global type u_sle from singlelineedit
end type
end forward

global type u_sle from singlelineedit
int Width=720
int Height=88
long BackColor=16777215
long TextColor=2696481
BorderStyle BorderStyle=StyleLowered!
string FaceName="Segoe UI"
int TextSize=-10
end type
global u_sle u_sle

forward prototypes
public subroutine of_set_size (string as_size)
public subroutine of_set_required (boolean ab_required)
end prototypes

type variables
boolean ib_required = false
long il_bg_normal = 16777215
long il_bg_required_empty = 16570367
long il_bg_required_error = 15132895
end variables

event constructor;

nvo_design_standards lnvo
lnvo = create nvo_design_standards

il_bg_normal = lnvo.of_get_color("background")

destroy lnvo

end event

event getfocus;

if ib_required and trim(this.Text) = "" then
	this.BackColor = il_bg_required_empty
else
	this.BackColor = il_bg_normal
end if

end event

event losefocus;

if ib_required and trim(this.Text) = "" then
	this.BackColor = il_bg_required_error
else
	this.BackColor = il_bg_normal
end if

end event

public subroutine of_set_size (string as_size)

nvo_design_standards lnvo
lnvo = create nvo_design_standards
this.Width = lnvo.of_get_control_width(as_size)
destroy lnvo

end subroutine

public subroutine of_set_required (boolean ab_required)

ib_required = ab_required

if ab_required and trim(this.Text) = "" then
	this.BackColor = il_bg_required_empty
end if

end subroutine

