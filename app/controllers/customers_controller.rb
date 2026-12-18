class CustomersController < ApplicationController
  before_action -> { require_role!(:office, :owner) }, only: %i[index show]
  before_action -> { require_role!(:office) }, only: %i[new create edit update]
  before_action :set_customer, only: %i[show edit update]

  def index
    @customers = Customer.search(params[:q].to_s).order(:name)
  end

  def show
    @jobs = @customer.jobs.includes(:technician).order(scheduled_start: :desc).limit(50)
  end

  def new
    @customer = Customer.new
  end

  def create
    @customer = Customer.new(customer_params)

    if @customer.save
      redirect_to after_create_path, notice: "Customer created successfully.",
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

  # When the office adds a customer from the booking form, carry on to
  # booking a job for them instead of stopping at the customer page.
  def after_create_path
    if params[:then] == "book"
      new_job_path(customer_id: @customer.id)
    else
      customer_path(@customer)
    end
  end

  def customer_params
    params.require(:customer).permit(
      :name, :email, :phone, :address, :notes
    )
  end
end
