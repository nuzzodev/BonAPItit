# app/controllers/suppliers_controller.rb
class SuppliersController < ApplicationController
  load_and_authorize_resource

  def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? Supplier.with_discarded : Supplier.kept
    @q = params[:q].to_s.strip
    scope = scope.where("name ILIKE :q OR rif ILIKE :q", q: "%#{@q}%") if @q.present?
    @pagy, @suppliers = pagy(scope.order(:name))
  end

  def show; end

  def new; end

  def create
    if @supplier.save
      respond_to do |format|
        format.html { redirect_to suppliers_path, notice: "Proveedor creado correctamente." }
        format.json do
          render json: {
            id: @supplier.id,
            name: @supplier.name,
            rif: @supplier.rif,
            phone: @supplier.phone,
            email: @supplier.email
          }, status: :created
        end
      end
    else
      respond_to do |format|
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: { errors: @supplier.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def search
    authorize! :read, Supplier
    q = params[:q].to_s.strip
    return render json: [] if q.length < 2

    suppliers = Supplier.kept
                       .where("name ILIKE :q OR rif ILIKE :q", q: "%#{q}%")
                       .order(:name)
                       .limit(20)

    render json: suppliers.map { |s|
      { id: s.id, name: s.name, rif: s.rif }
    }
  end

  def edit; end

  def update
    if @supplier.update(supplier_params)
      redirect_to suppliers_path, notice: "Proveedor actualizado correctamente."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @supplier.discard
    redirect_to suppliers_path, notice: "Proveedor descartado."
  end

  def restore
    @supplier = Supplier.with_discarded.find(params[:id])
    authorize! :update, @supplier
    @supplier.undiscard
    redirect_to suppliers_path(show_discarded: true), notice: "Proveedor restaurado."
  end

  private

  def supplier_params
    params.require(:supplier).permit(:rif, :name, :phone, :phone_secondary, :location, :email)
  end
end