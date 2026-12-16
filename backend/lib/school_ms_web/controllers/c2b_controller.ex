defmodule SchoolMsWeb.C2BController do
  @moduledoc """
  Daraja C2B callbacks. Each school's URLs carry its secret callback token:

      POST /api/payments/c2b/:token/validation
      POST /api/payments/c2b/:token/confirmation

  (Daraja refuses callback URLs containing words like "mpesa" or "safaricom".)
  """
  use SchoolMsWeb, :controller

  require Logger

  def validation(conn, %{"token" => token}) do
    case SchoolMs.Mpesa.validate(token) do
      :accept ->
        json(conn, %{"ResultCode" => "0", "ResultDesc" => "Accepted"})

      :unknown_school ->
        conn |> put_status(404) |> json(%{"ResultCode" => "C2B00016", "ResultDesc" => "Rejected"})
    end
  end

  def confirmation(conn, %{"token" => token} = params) do
    case SchoolMs.Mpesa.confirm(token, Map.delete(params, "token")) do
      {:ok, status} ->
        Logger.info("C2B #{params["TransID"]} #{status}")
        json(conn, %{"ResultCode" => 0, "ResultDesc" => "Accepted"})

      {:error, :unknown_school} ->
        conn |> put_status(404) |> json(%{"ResultCode" => 1, "ResultDesc" => "Unknown"})

      {:error, reason} ->
        Logger.error("C2B #{params["TransID"]} failed: #{inspect(reason)}")
        conn |> put_status(422) |> json(%{"ResultCode" => 1, "ResultDesc" => "Rejected"})
    end
  end
end
