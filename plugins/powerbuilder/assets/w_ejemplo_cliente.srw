$PBExportHeader$w_ejemplo_cliente.srw
forward
global type w_ejemplo_cliente from w_std_window
end type
type st_titulo from u_st within w_ejemplo_cliente
end type
type st_nombre_label from u_st within w_ejemplo_cliente
end type
type sle_nombre from u_sle within w_ejemplo_cliente
end type
type st_email_label from u_st within w_ejemplo_cliente
end type
type sle_email from u_sle within w_ejemplo_cliente
end type
type st_telefono_label from u_st within w_ejemplo_cliente
end type
type sle_telefono from u_sle within w_ejemplo_cliente
end type
type st_notas_label from u_st within w_ejemplo_cliente
end type
type mle_notas from u_mle within w_ejemplo_cliente
end type
type dw_lista from u_dw within w_ejemplo_cliente
end type
type cb_guardar from u_cb within w_ejemplo_cliente
end type
type cb_cancelar from u_cb within w_ejemplo_cliente
end type
end forward

global type w_ejemplo_cliente from w_std_window
int X=100
int Y=100
int Width=3200
int Height=2400
string Title="Gesti~ón de Clientes"
end type
global w_ejemplo_cliente w_ejemplo_cliente

type variables
string is_cliente_id = ""
end variables

event open;call super::open;

// Aplicar estilos que no se definen en design time
of_apply_standard_label_style(st_titulo, "title")
of_apply_standard_label_style(st_nombre_label, "header")
of_apply_standard_label_style(st_email_label, "header")
of_apply_standard_label_style(st_telefono_label, "header")
of_apply_standard_label_style(st_notas_label, "header")

of_apply_standard_field_style(sle_nombre, "large")
of_apply_standard_field_style(sle_email, "large")
of_apply_standard_field_style(sle_telefono, "medium")
of_apply_standard_multiline_style(mle_notas)

of_apply_standard_button_style(cb_guardar, "primary")
of_apply_standard_button_style(cb_cancelar, "cancel")

of_apply_standard_grid_style(dw_lista)

of_center_window()

end event

type st_titulo from u_st within w_ejemplo_cliente
int X=73
int Y=52
int Width=1600
int Height=100
string Text="Datos del Cliente"
end type

type st_nombre_label from u_st within w_ejemplo_cliente
int X=73
int Y=200
int Width=400
int Height=76
string Text="Nombre:"
end type

type sle_nombre from u_sle within w_ejemplo_cliente
int X=73
int Y=280
int Width=1200
int Height=88
int TabOrder=10
end type

type st_email_label from u_st within w_ejemplo_cliente
int X=73
int Y=400
int Width=400
int Height=76
string Text="Email:"
end type

type sle_email from u_sle within w_ejemplo_cliente
int X=73
int Y=480
int Width=1200
int Height=88
int TabOrder=20
end type

type st_telefono_label from u_st within w_ejemplo_cliente
int X=73
int Y=600
int Width=400
int Height=76
string Text="Tel~éfono:"
end type

type sle_telefono from u_sle within w_ejemplo_cliente
int X=73
int Y=680
int Width=720
int Height=88
int TabOrder=30
end type

type st_notas_label from u_st within w_ejemplo_cliente
int X=73
int Y=800
int Width=400
int Height=76
string Text="Notas:"
end type

type mle_notas from u_mle within w_ejemplo_cliente
int X=73
int Y=880
int Width=2000
int Height=320
int TabOrder=40
long BackColor=16777215
long TextColor=2696481
BorderStyle BorderStyle=StyleLowered!
string FaceName="Segoe UI"
int TextSize=-40
end type

type dw_lista from u_dw within w_ejemplo_cliente
int X=73
int Y=1260
int Width=2800
int Height=800
int TabOrder=50
end type

type cb_guardar from u_cb within w_ejemplo_cliente
int X=1800
int Y=2140
int Width=400
int Height=112
int TabOrder=60
string Text="Guardar"
end type

event cb_guardar::clicked;

if trim(sle_nombre.Text) = "" then
	MessageBox("Validaci~ón", "El nombre es requerido")
	sle_nombre.SetFocus()
	return
end if

// Aquí agregar lógica de guardado
MessageBox("~Éxito", "Cliente guardado correctamente")
this.Close()

end event

type cb_cancelar from u_cb within w_ejemplo_cliente
int X=2260
int Y=2140
int Width=400
int Height=112
int TabOrder=70
string Text="Cancelar"
end type

event cb_cancelar::clicked;

this.Close()

end event

