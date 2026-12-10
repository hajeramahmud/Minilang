class Main {
    public static void main(String[] args) {
        float[] prices = {10.5, 20.5, 30.5};

        prices[1] = 45.5;

        System.out.println(prices[0]);
        System.out.println(prices[1]);
        System.out.println(prices[2]);
    }
}