class CustomersController < ApplicationController
  before_action -> { require_role!(:office) }
  before_action :set_customer, only: %i[show edit update]

  def index
    @customers = Customer.search(params[:q]).order(:name)
  end

  def show
  end

  def new
    @customer = Customer.new
  end

  def create
    @customer = Customer.new(customer_params)

    if @customer.save
      redirect_to @customer, notice: "Customer created successfully.",
        status: :see_other
    else
      render :new, status: 422
    end
  end

  def edit
  end

  def update
    if @customer.update(customer_params)
      redirect_to @customer, notice: "Customer updated successfully.",
        status: :see_other
    else
      render :edit, status: 422
    end
  end

  private

  def set_customer
    @customer = Customer.find(params[:id])
  end

  def customer_params
    params.require(:customer).permit(
      :name, :email, :phone, :address, :notes
    )
  end
end
