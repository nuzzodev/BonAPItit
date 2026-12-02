# app/controllers/customers_controller.rb
class CustomersController < ApplicationController
  load_and_authorize_resource

  def index
    @show_discarded = params[:show_discarded].present?
    scope = @show_discarded ? Customer.with_discarded : Customer.kept
    @q = params[:q].to_s.strip
    scope = scope.where("full_name ILIKE :q OR document_number ILIKE :q", q: "%#{@q}%") if @q.present?
    @pagy, @customers = pagy(scope.order(:full_name))
  end

  def show; end

  def new; end

  def create
    if @customer.save
      respond_to do |format|
        format.html { redirect_to customers_path, notice: "Cliente creado correctamente." }
        format.json { render json: { id: @customer.id, full_name: @customer.full_name, document_number: @customer.document_number }, status: :created }
      end
    else
      respond_to do |format|
        format.html { render :new, status: :unprocessable_entity }
        format.json { render json: { errors: @customer.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def search
    authorize! :read, Customer
    customers = Customers::Search.call(query: params[:q])
    render json: customers.map { |c|
      { id: c.id, full_name: c.full_name, document_number: c.document_number }
    }
  end

  def edit; end

  def update
    if @customer.update(customer_params)
      redirect_to customers_path, notice: "Cliente actualizado correctamente."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @customer.discard
    redirect_to customers_path, notice: "Cliente descartado."
  end

  def restore
    @customer = Customer.with_discarded.find(params[:id])
    authorize! :update, @customer
    @customer.undiscard
    redirect_to customers_path(show_discarded: true), notice: "Cliente restaurado."
  end

  private

  def customer_params
    params.require(:customer).permit(:full_name, :document_number, :phone, :email, :address)
  end
end