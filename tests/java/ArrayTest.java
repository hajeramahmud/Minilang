class Main {
    public static void main(String[] args) {
        int[] numbers = {10, 20, 30, 40};

        System.out.println(numbers[0]);

        numbers[1] = 50;

        System.out.println(numbers[1]);
        System.out.println(numbers.length);

        int i = 0;

        while (i < numbers.length) {
            System.out.println(numbers[i]);
            i = i + 1;
        }
    }
}